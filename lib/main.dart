import 'package:flutter/material.dart';

import 'pages/downloads_page.dart';
import 'pages/duplicates_page.dart';
import 'pages/home_page.dart';
import 'pages/library_page.dart';
import 'pages/package_page.dart';
import 'pages/plugins_page.dart';
import 'pages/settings_page.dart';
import 'services/aggregate/active_sources.dart';
import 'services/account/account_controller.dart';
import 'services/download/download_manager.dart';
import 'services/manga_api.dart';
import 'services/sync/sync_service.dart';
import 'services/sync/sync_store.dart';
import 'services/storage/history_store.dart';
import 'services/storage/library_store.dart';
import 'services/storage/storage_settings.dart';
import 'services/storage/view_mode.dart';
import 'services/source/manga_source.dart';
import 'services/download/auto_download.dart';
import 'services/reader/reader_display.dart';
import 'services/theme_store.dart';
import 'theme/app_theme.dart';
import 'utils/responsive.dart';
import 'widgets/app_logo.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MeTruyenApp());
}

class MeTruyenApp extends StatelessWidget {
  const MeTruyenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeStore.instance.mode,
      builder: (context, mode, _) => MaterialApp(
        title: 'Mê Truyện Tranh',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: mode,
        scrollBehavior: const AppScrollBehavior(),
        home: const _Root(),
      ),
    );
  }
}

class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  late final MangaApi _api = MangaApi();
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // Nạp TRƯỚC: mọi đường dẫn tải về giải qua đây, chạy song song là có lúc
    // DownloadManager hỏi thư mục lúc nó còn rỗng.
    await StorageSettings.instance.load();
    await Future.wait([
      LibraryStore.instance.load(),
      HistoryStore.instance.load(),
      SyncStore.instance.load(),
      DownloadManager.instance.init(),
      ThemeStore.instance.load(),
      ReaderDisplayStore.instance.load(),
      ViewModeStore.instance.load(),
      // Tập nguồn đang bật — trang chủ cần biết NGAY lúc dựng (kho trên đĩa
      // đọc bất đồng bộ), nên nạp trước khi rời màn splash.
      ActiveSources.instance.load(),
    ]);
    // Nối đồng bộ vào app (Firebase REST cho user ẩn danh + Firestore).
    SyncService.instance.configure();
    // Tự tải chương khi đọc (WiFi-only, tự tải tiếp khi có WiFi lại).
    AutoDownloadService.instance.configure(api: _api);
    final saved = await SourceStore.read();
    _api.restoreSource(saved);
    // Khôi phục phiên tài khoản đã lưu (nếu có) — chạy song song, lỗi mạng thì
    // giữ phiên để UI báo "Đăng nhập lại" chứ không làm chậm màn khởi động.
    AccountController.instance.restore();
    if (!mounted) return;
    setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const _Splash();
    return _RootShell(api: _api);
  }
}

/// Màn chờ lúc đọc dữ liệu đã lưu — có logo để không phải nhìn màn trắng trơn.
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLogo(size: 72),
            const SizedBox(height: AppSpace.section),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Một mục điều hướng: icon nghỉ/chọn, nhãn, và cách dựng màn tương ứng.
typedef _Destination = ({IconData icon, IconData active, String label});

class _RootShell extends StatefulWidget {
  final MangaApi api;
  const _RootShell({required this.api});

  @override
  State<_RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<_RootShell> {
  int _index = 0;

  /// Vị trí tab "Thư viện" — chỗ treo chấm đỏ báo có chương mới.
  static const int _libraryTab = 1;

  @override
  void initState() {
    super.initState();
    // Lịch sử bị ghi từ nhiều phía (đọc chương, trộn sao lưu, lượt soát chương
    // mới) — nghe thẳng kho thay vì đoán lúc nào cần vẽ lại chấm đỏ.
    HistoryStore.instance.addListener(_onHistoryChanged);
  }

  @override
  void dispose() {
    HistoryStore.instance.removeListener(_onHistoryChanged);
    super.dispose();
  }

  void _onHistoryChanged() {
    if (mounted) setState(() {});
  }

  /// Bọc icon tab "Thư viện" bằng chấm đỏ đếm số truyện vừa ra chương mới.
  /// Các tab khác trả về icon trần.
  Widget _icon(int i, IconData icon) {
    final count = i == _libraryTab ? HistoryStore.instance.freshCount : 0;
    if (count <= 0) return Icon(icon);
    return Badge.count(count: count, child: Icon(icon));
  }

  /// Chỉ dựng tab đã mở. IndexedStack dựng SẴN mọi child, nên trước đây mở app
  /// là 8 màn cùng chạy `initState` — 8 lượt gọi mạng/đọc đĩa cho thứ người
  /// dùng chưa nhìn. Tab đã mở vẫn nằm trong stack nên không mất trạng thái.
  final Set<int> _built = {0};

  /// Bao nhiêu mục đầu được coi là chính — thanh dưới trên điện thoại chỉ giữ
  /// chừng này, phần còn lại nằm sau nút "Thêm".
  static const int _primaryCount = 3;

  /// 7 màn hình theo đúng app Electron gốc (Mê Truyện Tranh).
  ///
  /// ⚠️ Thứ tự này cũng là thứ tự tab **và** là mục mở đầu khi bật app. Trước
  /// đây "Tải truyện" đứng đầu: mở app lần đầu là một danh sách tải rỗng, chưa
  /// thấy truyện nào để mà tải. Ba mục đầu giờ là ba việc hằng ngày (duyệt →
  /// tủ → tải), đúng thứ tự đó cũng vừa vặn thanh dưới trên điện thoại.
  static const List<_Destination> _destinations = [
    (
      icon: Icons.auto_awesome_outlined,
      active: Icons.auto_awesome,
      label: 'Mới cập nhật',
    ),
    (
      icon: Icons.auto_stories_outlined,
      active: Icons.auto_stories,
      label: 'Thư viện',
    ),
    (
      icon: Icons.download_outlined,
      active: Icons.download,
      label: 'Tải truyện',
    ),
    (
      icon: Icons.inventory_2_outlined,
      active: Icons.inventory_2,
      label: 'Đóng gói',
    ),
    (
      icon: Icons.content_copy_outlined,
      active: Icons.content_copy,
      label: 'Ảnh trùng',
    ),
    (icon: Icons.extension_outlined, active: Icons.extension, label: 'Plugin'),
    (icon: Icons.settings_outlined, active: Icons.settings, label: 'Cài đặt'),
  ];

  Widget _pageAt(int i) => switch (i) {
    0 => HomePage(api: widget.api),
    // Tủ rỗng thì nút trong màn rỗng phải đưa được người dùng đi đâu đó —
    // shell là chỗ duy nhất biết tab nào là tab duyệt truyện.
    1 => LibraryPage(api: widget.api, onExplore: () => _select(0)),
    2 => DownloadsPage(api: widget.api, onExplore: () => _select(0)),
    3 => PackagePage(onExplore: () => _select(0)),
    4 => DuplicatesPage(
      onExplore: () => _select(0),
      onOpenLibrary: () => _select(1),
    ),
    5 => PluginsPage(api: widget.api),
    _ => const SettingsPage(),
  };

  void _select(int i) => setState(() {
    _built.add(i);
    _index = i;
  });

  @override
  Widget build(BuildContext context) {
    final content = IndexedStack(
      index: _index,
      children: [
        for (var i = 0; i < _destinations.length; i++)
          _built.contains(i) ? _pageAt(i) : const SizedBox.shrink(),
      ],
    );

    final width = MediaQuery.sizeOf(context).width;
    if (width < Breakpoints.medium) return _compact(content);

    final extended = width >= Breakpoints.expanded;
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: extended,
            minExtendedWidth: 208,
            selectedIndex: _index,
            onDestinationSelected: _select,
            labelType: extended
                ? NavigationRailLabelType.none
                : NavigationRailLabelType.all,
            leading: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: extended ? AppSpace.loose : 0,
                vertical: AppSpace.normal,
              ),
              child: AppLogo(size: 40, showText: extended),
            ),
            destinations: [
              for (var i = 0; i < _destinations.length; i++)
                NavigationRailDestination(
                  icon: _icon(i, _destinations[i].icon),
                  selectedIcon: _icon(i, _destinations[i].active),
                  label: Text(_destinations[i].label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: content),
        ],
      ),
    );
  }

  /// Bảng "Thêm": các mục ít dùng, mở từ thanh dưới.
  Future<void> _openMore() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = _primaryCount; i < _destinations.length; i++)
              ListTile(
                leading: Icon(
                  i == _index ? _destinations[i].active : _destinations[i].icon,
                ),
                title: Text(_destinations[i].label),
                selected: i == _index,
                onTap: () => Navigator.of(sheet).pop(i),
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) _select(picked);
  }

  /// Điện thoại: thanh điều hướng dưới cùng.
  ///
  /// Trước đây là drawer: mọi lần đổi màn đều mất hai thao tác (mở menu → chọn)
  /// và phải với tới góc trên trái — chỗ khó với nhất khi cầm một tay. Ba mục
  /// hay dùng giờ nằm trong tầm ngón cái; bốn mục phụ vào bảng "Thêm".
  ///
  /// Không còn app bar riêng: mỗi màn đã tự có tiêu đề của nó, thêm một thanh
  /// nữa là lặp tên và mất ~56px chiều cao — trên điện thoại đó là gần một
  /// hàng bìa truyện.
  Widget _compact(Widget content) {
    final inMore = _index >= _primaryCount;
    return Scaffold(
      body: content,
      bottomNavigationBar: NavigationBar(
        // Đang ở màn phụ thì sáng ô "Thêm" — để trống hay giữ ô cũ đều làm
        // người dùng tưởng mình vẫn đang ở tab trước.
        selectedIndex: inMore ? _primaryCount : _index,
        onDestinationSelected: (i) =>
            i == _primaryCount ? _openMore() : _select(i),
        destinations: [
          for (var i = 0; i < _primaryCount; i++)
            NavigationDestination(
              icon: _icon(i, _destinations[i].icon),
              selectedIcon: _icon(i, _destinations[i].active),
              label: _destinations[i].label,
            ),
          NavigationDestination(
            icon: const Icon(Icons.more_horiz),
            // Ở màn phụ thì nhãn nói rõ đang xem gì, không chỉ "Thêm".
            label: inMore ? _destinations[_index].label : 'Thêm',
          ),
        ],
      ),
    );
  }
}

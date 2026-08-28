import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../services/reader/reader_display.dart';
import 'reader_key_handler.dart';
import 'reader_page_image.dart';

/// Dải đọc dọc liên tục: tất cả trang của chương xếp chồng, cuộn một mạch —
/// đúng cách đọc truyện tranh, thay cho lật ngang từng trang.
///
/// Nơi gọi phải gắn `key: ValueKey(chapterId)` để đổi chương là dựng lại state
/// sạch (vị trí cuộn, số trang đang đọc) thay vì phải gỡ rối trong
/// `didUpdateWidget`.
class ReaderStrip extends StatefulWidget {
  final List<String> pages;
  final bool offline;

  /// Trang mở đầu (khôi phục từ lịch sử đọc). 0 = đọc từ đầu chương.
  final int initialPage;

  final ValueChanged<int> onPageChanged;

  /// Chạm vào dải: bật/tắt thanh điều khiển.
  final VoidCallback onTap;

  /// Cuộn xuống: giấu thanh điều khiển đi cho trống chỗ đọc.
  final VoidCallback onScrollForward;

  /// Khối cuối chương (nút sang chương sau).
  final Widget footer;

  /// Đổi chương bằng bàn phím `←`/`→` (máy bàn). `null` nghĩa là đầu kia không
  /// có chương nào để sang. Khi cả hai đều `null` thì tắt hẳn xử lý phím để
  /// dải không vô tình giữ focus. Phím cuộn `↑↓`/`PageUp`/`PageDown` dải tự
  /// xử lý nội bộ vì nó sở hữu `ScrollController`.
  final VoidCallback? onPrevChapter;
  final VoidCallback? onNextChapter;

  /// Khoảng cách dọc giữa các trang (0 = dính liền). Lấy từ tuỳ chọn hiển thị.
  final double gap;

  /// Cách ảnh khớp vào màn hình — từ tuỳ chọn hiển thị.
  final ReaderFit fit;

  const ReaderStrip({
    super.key,
    required this.pages,
    required this.offline,
    required this.initialPage,
    required this.onPageChanged,
    required this.onTap,
    required this.onScrollForward,
    required this.footer,
    this.onPrevChapter,
    this.onNextChapter,
    this.gap = 0,
    this.fit = ReaderFit.width,
  });

  @override
  State<ReaderStrip> createState() => _ReaderStripState();
}

class _ReaderStripState extends State<ReaderStrip> {
  /// Dựng trước ngần này *màn hình* ảnh ngoài khung nhìn. Cuộn nhanh mà ảnh
  /// chưa kịp tải thì người đọc chỉ thấy dải xám. Đếm theo viewport chứ không
  /// theo pixel cứng — điện thoại và desktop cần lượng đệm rất khác nhau.
  static const ScrollCacheExtent _cacheExtent = ScrollCacheExtent.viewport(1.5);

  /// Số nhịp nhắm lại khi đưa về trang đang đọc dở. Chiều cao trang chỉ ước
  /// lượng được cho tới lúc ảnh về, nên nhắm dần; nhắm mãi thì giật màn hình.
  static const int _restorePasses = 4;

  final ScrollController _scroll = ScrollController();

  /// index trang -> key, để đo được trang nào đang che mép trên khung nhìn.
  final Map<int, GlobalKey> _keys = {};

  int _current = 0;
  bool _measureScheduled = false;

  @override
  void initState() {
    super.initState();
    _current = widget.initialPage;
    _scroll.addListener(_onScroll);
    _restore();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Đưa dải về trang đang đọc dở. Không `await` ở nơi gọi: hàm này chờ khung
  /// hình, mà khung hình chỉ dựng được khi nơi gọi đã nhả luồng.
  Future<void> _restore() async {
    final target = widget.initialPage;
    if (target <= 0 || widget.pages.length < 2) return;
    for (var pass = 0; pass < _restorePasses; pass++) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_scroll.hasClients) return;

      // Trang đích đã được dựng -> canh chính xác rồi dừng.
      final targetContext = _keys[target]?.currentContext;
      if (targetContext != null && targetContext.mounted) {
        await Scrollable.ensureVisible(
          targetContext,
          alignment: 0,
          duration: Duration.zero,
        );
        return;
      }
      // Chưa dựng tới: `ListView.builder` chỉ ước lượng `maxScrollExtent`, nên
      // nhảy theo tỉ lệ để kéo trang đích vào vùng dựng, vòng sau canh lại.
      final position = _scroll.position;
      if (!position.hasContentDimensions) continue;
      final estimate =
          position.maxScrollExtent * (target / widget.pages.length);
      _scroll.jumpTo(estimate.clamp(0.0, position.maxScrollExtent));
    }
  }

  void _onScroll() {
    if (_scroll.position.userScrollDirection == ScrollDirection.reverse) {
      widget.onScrollForward();
    }
    // Đo SAU khung hình: lúc listener chạy, các trang vẫn nằm ở chỗ của khung
    // hình trước — đọc ngay là số trang luôn trễ một nhịp. Gộp về một lần mỗi
    // khung hình luôn, khỏi đo lại cho từng sự kiện cuộn.
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      if (!mounted) return;
      final index = _visibleIndex();
      if (index == null || index == _current) return;
      _current = index;
      widget.onPageChanged(index);
    });
  }

  /// Trang đang đọc = trang che mép trên khung nhìn. Chỉ trang đang hiển thị
  /// mới có `currentContext`, nên vòng lặp này chạy trên vài phần tử.
  int? _visibleIndex() {
    final viewport = context.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize) return null;
    final viewportTop = viewport.localToGlobal(Offset.zero).dy;

    int? nearest;
    var nearestDistance = double.infinity;
    for (final entry in _keys.entries) {
      final itemContext = entry.value.currentContext;
      if (itemContext == null) continue;
      final box = itemContext.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;

      final top = box.localToGlobal(Offset.zero).dy - viewportTop;
      if (top <= 0 && top + box.size.height > 0) return entry.key;
      if (top.abs() < nearestDistance) {
        nearestDistance = top.abs();
        nearest = entry.key;
      }
    }
    return nearest;
  }

  /// Trình xử lý phím — chỉ dựng khi có chương để đổi (bàn phím `←`/`→` hoặc
  /// cuộn `↑↓`/`PageUp`/`PageDown`). Vô chương trống thì bỏ qua để không giữ
  /// focus vô ích.
  ReaderKeyHandler? _keyHandler;

  @override
  Widget build(BuildContext context) {
    // Bật xử lý phím khi có đầu kia để `←`/`→` đổi chương. Handler tự kiểm
    // `.hasClients` lúc gõ, không cần đụng `.position` ngay trong build — lúc
    // này dải chưa gắn controller vào ListView nên `.position` chưa có.
    final needKeyboard =
        widget.onPrevChapter != null || widget.onNextChapter != null;

    // Đo khung nhìn để chế độ "khớp màn hình" biết thu ảnh vào đúng tầm mắt.
    final list = LayoutBuilder(
      builder: (context, constraints) {
        final viewportHeight = constraints.maxHeight;
        return ListView.builder(
          controller: _scroll,
          scrollCacheExtent: _cacheExtent,
          padding: EdgeInsets.zero,
          itemCount: widget.pages.length + 1,
          itemBuilder: (context, i) {
            if (i == widget.pages.length) return widget.footer;
            return KeyedSubtree(
              key: _keys.putIfAbsent(i, GlobalKey.new),
              child: Padding(
                padding: EdgeInsets.only(bottom: widget.gap),
                child: ReaderPageImage(
                  path: widget.pages[i],
                  offline: widget.offline,
                  fit: widget.fit,
                  viewportHeight: viewportHeight,
                ),
              ),
            );
          },
        );
      },
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      // Cả dải là một nút ngầm bật/tắt điều khiển — khai báo để screen reader
      // đọc được, không có là nó câm.
      child: Semantics(
        button: true,
        label: 'Bật/tắt thanh điều khiển',
        child: needKeyboard ? _wrapKeyboard(list) : list,
      ),
    );
  }

  /// Quấn dải vào `Focus` để nhận phím tắt (máy bàn). `←`/`→` đổi chương,
  /// `↑↓`/`PageUp`/`PageDown` cuộn. `Focus` nhận phím khi người dùng chạm vào.
  Widget _wrapKeyboard(Widget child) {
    _keyHandler ??= ReaderKeyHandler(
      scroll: _scroll,
      onPrevChapter: widget.onPrevChapter ?? () {},
      onNextChapter: widget.onNextChapter ?? () {},
    );
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (_keyHandler!.handleKey(event)) return KeyEventResult.handled;
        return KeyEventResult.ignored;
      },
      child: child,
    );
  }
}

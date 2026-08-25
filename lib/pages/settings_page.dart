import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/download/download_manager.dart';
import '../services/storage/library_store.dart';
import '../services/storage/persist.dart';
import '../services/storage/storage_cleaner.dart';
import '../services/storage/storage_settings.dart';
import '../theme/tokens.dart';
import 'settings/cleanup_section.dart';
import 'settings/setting_tile.dart';
import 'settings/storage_folder_field.dart';
import 'settings/theme_mode_field.dart';

/// Màn Cài đặt: giao diện, thư mục tải truyện và thông tin bộ nhớ.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final TextEditingController _folder = TextEditingController();

  String? _running;
  String _size = '0 B';
  String? _sizeError;
  bool _measuring = true;

  @override
  void initState() {
    super.initState();
    _folder.text = StorageSettings.instance.root.value;
    StorageSettings.instance.root.addListener(_onRootChanged);
    _measure();
  }

  @override
  void dispose() {
    StorageSettings.instance.root.removeListener(_onRootChanged);
    _folder.dispose();
    super.dispose();
  }

  void _onRootChanged() {
    _folder.text = StorageSettings.instance.root.value;
    _measure();
  }

  Future<void> _measure() async {
    setState(() => _measuring = true);
    try {
      final dir = await PersistFile.mangaRoot();
      var bytes = 0;
      await for (final f in dir.list(recursive: true)) {
        if (f is File) bytes += await f.length();
      }
      if (!mounted) return;
      setState(() {
        _size = _fmt(bytes);
        _sizeError = null;
        _measuring = false;
      });
    } catch (e) {
      // Nuốt im lặng thì dòng dung lượng kẹt "Đang đọc…" vĩnh viễn — nói ra.
      if (!mounted) return;
      setState(() {
        _sizeError = e.toString();
        _measuring = false;
      });
    }
  }

  Future<void> _applyFolder(String path) async {
    try {
      await StorageSettings.instance.setRoot(path);
      _snack('Đã đổi thư mục tải truyện.');
    } catch (e) {
      // Trả ô nhập về giá trị đang thật sự dùng, đừng để nó hiện đường dẫn
      // hỏng như thể đã lưu.
      _folder.text = StorageSettings.instance.root.value;
      _snack('Không dùng được thư mục này: $e');
    }
  }

  Future<void> _pickFolder() async {
    final current = StorageSettings.instance.root.value;
    // Chỉ gợi ý thư mục hiện tại khi nó có thật, kẻo hộp thoại lỗi vì path rác.
    final start = await Directory(current).exists() ? current : null;
    String? picked;
    try {
      picked = await FilePicker.getDirectoryPath(
        dialogTitle: 'Chọn thư mục tải truyện',
        initialDirectory: start,
        lockParentWindow: true,
      );
    } on MissingPluginException {
      // Bộ chọn thư mục là plugin native: thêm vào pubspec rồi hot reload thì
      // binary đang chạy vẫn chưa có nó. Nói đúng nguyên nhân + lối đi vòng,
      // đừng đổ cho "nền tảng không hỗ trợ".
      _snack(
        'Chưa nạp được bộ chọn thư mục — cần chạy lại app (hot reload không '
        'nạp plugin native). Tạm thời cứ gõ đường dẫn vào ô rồi nhấn Enter.',
      );
      return;
    } catch (e) {
      _snack('Không mở được hộp thoại chọn thư mục: $e');
      return;
    }
    if (picked == null || picked.isEmpty) return; // người dùng bấm huỷ
    await _applyFolder(picked);
  }

  Future<void> _openFolder() async {
    try {
      final dir = await PersistFile.mangaRoot();
      final command = Platform.isMacOS
          ? 'open'
          : (Platform.isWindows ? 'explorer' : 'xdg-open');
      await Process.run(command, [dir.path]);
    } catch (e) {
      _snack('Không mở được thư mục: $e');
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  List<CleanupAction> get _cleanupActions => [
    (
      icon: Icons.image_outlined,
      label: 'Xoá cache ảnh',
      hint: 'Ảnh bìa và trang truyện đã tải tạm. Xoá xong app tải lại khi cần.',
      destructive: false,
      run: () => _runCleanup('Xoá cache ảnh', StorageCleaner.clearImageCache),
    ),
    (
      icon: Icons.healing_outlined,
      label: 'Dọn mục hỏng',
      hint:
          'Chương ghi là "đã tải" nhưng file không còn (hay gặp sau khi đổi '
          'thư mục lưu). Không xoá file nào.',
      destructive: false,
      run: () => _runCleanup('Dọn mục hỏng', StorageCleaner.pruneMissing),
    ),
    (
      icon: Icons.folder_delete_outlined,
      label: 'Xoá file CBZ',
      hint: 'File đã xuất ở màn Đóng gói. Truyện đã tải vẫn còn.',
      destructive: true,
      run: () => _runCleanup(
        'Xoá file CBZ',
        StorageCleaner.deleteExports,
        confirm: (
          title: 'Xoá file CBZ đã xuất?',
          body: 'Mọi file .cbz trong thư mục xuất sẽ bị xoá, không hoàn tác được.',
        ),
      ),
    ),
    (
      icon: Icons.delete_sweep_outlined,
      label: 'Xoá chương đã tải',
      hint: 'Giải phóng nhiều chỗ nhất. Tủ truyện và lịch sử đọc vẫn giữ.',
      destructive: true,
      run: () => _runCleanup(
        'Xoá chương đã tải',
        StorageCleaner.deleteAllChapters,
        confirm: (
          title: 'Xoá tất cả chương đã tải?',
          body: 'Ảnh của mọi chương sẽ bị xoá khỏi máy, không hoàn tác được. '
              'Truyện vẫn đọc online được như thường.',
        ),
      ),
    ),
  ];

  /// Chạy một thao tác dọn: hỏi trước nếu có [confirm], khoá nút trong lúc
  /// chạy, rồi báo kết quả và tính lại dung lượng.
  Future<void> _runCleanup(
    String label,
    Future<CleanupOutcome> Function() action, {
    ({String title, String body})? confirm,
  }) async {
    if (confirm != null && !await _askConfirm(confirm.title, confirm.body)) {
      return;
    }
    setState(() => _running = label);
    try {
      final outcome = await action();
      _snack(outcome.message);
    } catch (e) {
      _snack('$label thất bại: $e');
    } finally {
      if (mounted) setState(() => _running = null);
      await _measure();
    }
  }

  Future<bool> _askConfirm(String title, String body) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  String _fmt(int bytes) {
    if (bytes >= 1 << 30) return '${(bytes / (1 << 30)).toStringAsFixed(2)} GB';
    if (bytes >= 1 << 20) return '${(bytes / (1 << 20)).toStringAsFixed(1)} MB';
    if (bytes >= 1 << 10) return '${(bytes / (1 << 10)).toStringAsFixed(0)} KB';
    return '$bytes B';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.page),
        children: [
          Text('Cài đặt', style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpace.loose),

          const ThemeModeField(),
          const Divider(height: 1),

          // Hai số này đổi khi người dùng theo dõi/tải ở màn khác — phải nghe
          // store, đọc thẳng `instance` thì màn này đứng số cũ mãi.
          ListenableBuilder(
            listenable: Listenable.merge([
              LibraryStore.instance,
              DownloadManager.instance,
            ]),
            builder: (context, _) => Column(
              children: [
                SettingTile(
                  icon: Icons.favorite_outline,
                  title: 'Tủ truyện',
                  subtitle:
                      '${LibraryStore.instance.items.length} truyện đang theo dõi',
                ),
                const Divider(height: 1),
                SettingTile(
                  icon: Icons.download_outlined,
                  title: 'Đã tải',
                  subtitle: '${DownloadManager.instance.tasks.length} chương',
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          const SizedBox(height: AppSpace.normal),
          ValueListenableBuilder<String>(
            valueListenable: StorageSettings.instance.root,
            builder: (context, _, _) => StorageFolderField(
              controller: _folder,
              isDefault: StorageSettings.instance.isDefault,
              onSubmitted: _applyFolder,
              onPick: _pickFolder,
              onReset: () => _applyFolder(StorageSettings.instance.defaultRoot),
              onOpen: _openFolder,
            ),
          ),
          const SizedBox(height: AppSpace.normal),
          const Divider(height: 1),

          SettingTile(
            icon: Icons.storage_outlined,
            title: 'Dung lượng đã dùng',
            subtitle: _measuring
                ? 'Đang tính…'
                : (_sizeError == null ? _size : 'Không đọc được'),
          ),
          const Divider(height: 1),

          const SizedBox(height: AppSpace.normal),
          CleanupSection(actions: _cleanupActions, running: _running),

          const SizedBox(height: AppSpace.section),
          const Divider(),
          Text(
            'Bản dựng lại bằng Flutter — mô phỏng cấu trúc app Mê Truyện Tranh '
            '(Electron) gốc. '
            'Phần crawler 60+ nguồn & đóng gói CBZ/PDF bằng native (Node) không '
            'port sang Flutter được.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

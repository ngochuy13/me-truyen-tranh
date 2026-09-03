import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/storage/persist.dart';
import '../services/storage/storage_settings.dart';
import '../theme/tokens.dart';
import '../utils/responsive.dart';
import '../widgets/section_header.dart';
import 'settings/account_section.dart';
import 'settings/backup_section.dart';
import 'settings/sync_section.dart';
import 'settings/cleanup_section.dart';
import 'settings/collection_counters.dart';
import 'settings/download_settings_section.dart';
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

  String _fmt(int bytes) {
    if (bytes >= 1 << 30) return '${(bytes / (1 << 30)).toStringAsFixed(2)} GB';
    if (bytes >= 1 << 20) return '${(bytes / (1 << 20)).toStringAsFixed(1)} MB';
    if (bytes >= 1 << 10) return '${(bytes / (1 << 10)).toStringAsFixed(0)} KB';
    return '$bytes B';
  }

  /// Lề ngang: desktop thoáng, điện thoại sát mép hơn.
  double _gutter(BuildContext context) =>
      Breakpoints.isWide(context) ? AppSpace.page : AppSpace.loose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gutter = _gutter(context);
    return SafeArea(
      // Cài đặt là một cột dòng chữ: trên màn rộng để nó trải hết bề ngang thì
      // nhãn ở trái mà giá trị tít bên phải, mắt phải quét cả gang tay.
      child: ContentWidth(
        maxWidth: 760,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            gutter,
            AppSpace.loose,
            gutter,
            AppSpace.page,
          ),
          children: [
            Text('Cài đặt', style: theme.textTheme.headlineSmall),
            const SizedBox(height: AppSpace.section),

            // Trước đây cả màn là một dãy dòng ngăn nhau bằng Divider, không
            // nhóm: tìm mục sao lưu phải đọc hết từ đầu. Chia mục có tên.
            const SectionHeader(title: 'Giao diện'),
            const ThemeModeField(),
            const SizedBox(height: AppSpace.section),

            const SectionHeader(title: 'Tài khoản'),
            const AccountSection(),
            const Divider(height: 1),
            const CollectionCounters(),
            const SizedBox(height: AppSpace.section),

            const SectionHeader(title: 'Lưu trữ'),
            ValueListenableBuilder<String>(
              valueListenable: StorageSettings.instance.root,
              builder: (context, _, _) => StorageFolderField(
                controller: _folder,
                isDefault: StorageSettings.instance.isDefault,
                onSubmitted: _applyFolder,
                onPick: _pickFolder,
                onReset: () =>
                    _applyFolder(StorageSettings.instance.defaultRoot),
                onOpen: _openFolder,
              ),
            ),
            const SizedBox(height: AppSpace.normal),
            SettingTile(
              icon: Icons.storage_outlined,
              title: 'Dung lượng đã dùng',
              subtitle: _measuring
                  ? 'Đang tính…'
                  : (_sizeError == null
                        ? _size
                        : 'Không đọc được: $_sizeError'),
              subtitleColor: _sizeError == null ? null : context.palette.warn,
              // Đo lại được ngay tại chỗ: dung lượng đổi mỗi lần tải hay dọn,
              // mà trước đây chỉ đo một lần lúc mở màn.
              trailing: _measuring
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : IconButton(
                      tooltip: 'Đo lại',
                      icon: const Icon(Icons.refresh_rounded),
                      onPressed: _measure,
                    ),
            ),
            const SizedBox(height: AppSpace.normal),
            CleanupSection(onFinished: _measure),
            const SizedBox(height: AppSpace.section),

            const SectionHeader(title: 'Tải xuống'),
            const DownloadSettingsSection(),
            const SizedBox(height: AppSpace.section),

            const SectionHeader(title: 'Sao lưu & đồng bộ'),
            const BackupSection(),
            const SizedBox(height: AppSpace.loose),
            const SyncSection(),
            const SizedBox(height: AppSpace.section),

            const Divider(),
            Text(
              'Bản dựng lại bằng Flutter — mô phỏng cấu trúc app Mê Truyện '
              'Tranh (Electron) gốc. '
              'Phần crawler 60+ nguồn & đóng gói CBZ/PDF bằng native (Node) '
              'không port sang Flutter được.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

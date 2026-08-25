import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../services/download/download_manager.dart';
import '../services/storage/library_store.dart';
import '../services/theme_store.dart';
import '../theme/tokens.dart';

/// Màn Cài đặt (mirror app Electron cũ): giao diện + thông tin bộ nhớ.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String? _storagePath;
  String _size = '0 B';
  String? _storageError;

  @override
  void initState() {
    super.initState();
    _loadStorage();
  }

  String _themeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'Sáng',
    ThemeMode.dark => 'Tối',
    ThemeMode.system => 'Theo hệ thống',
  };

  Future<void> _loadStorage() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final mangaDir = Directory('${docs.path}/manga');
      var bytes = 0;
      if (await mangaDir.exists()) {
        await for (final f in mangaDir.list(recursive: true)) {
          if (f is File) bytes += await f.length();
        }
      }
      if (!mounted) return;
      setState(() {
        _storagePath = docs.path;
        _size = _fmt(bytes);
        _storageError = null;
      });
    } catch (e) {
      // Nuốt im lặng thì hai dòng dưới kẹt "Đang đọc…" vĩnh viễn — nói ra.
      if (!mounted) return;
      setState(() => _storageError = e.toString());
    }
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

          ValueListenableBuilder<ThemeMode>(
            valueListenable: ThemeStore.instance.mode,
            builder: (context, mode, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SettingTile(
                  icon: Icons.dark_mode_outlined,
                  title: 'Giao diện',
                  subtitle: _themeLabel(mode),
                ),
                // Ba lựa chọn xuống hàng riêng: nhét vào `trailing` của
                // ListTile là tràn ngang trên màn hẹp.
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.normal),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('Hệ thống'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Sáng'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Tối'),
                        ),
                      ],
                      selected: {mode},
                      onSelectionChanged: (sel) =>
                          ThemeStore.instance.setMode(sel.first),
                    ),
                  ),
                ),
              ],
            ),
          ),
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
                _SettingTile(
                  icon: Icons.favorite_outline,
                  title: 'Tủ truyện',
                  subtitle:
                      '${LibraryStore.instance.items.length} truyện đang theo dõi',
                ),
                const Divider(height: 1),
                _SettingTile(
                  icon: Icons.download_outlined,
                  title: 'Đã tải',
                  subtitle: '${DownloadManager.instance.tasks.length} chương',
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          _SettingTile(
            icon: Icons.folder_outlined,
            title: 'Thư mục dữ liệu',
            subtitle: _storagePath ?? _storageError ?? 'Đang đọc…',
          ),
          const Divider(height: 1),
          _SettingTile(
            icon: Icons.storage_outlined,
            title: 'Dung lượng đã dùng',
            subtitle: _storageError == null ? _size : 'Không đọc được',
          ),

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

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _SettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: p.accentOnSurface),
      title: Text(title, style: theme.textTheme.titleSmall),
      subtitle: Text(subtitle, style: theme.textTheme.bodySmall),
    );
  }
}

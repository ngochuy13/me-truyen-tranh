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
  late String _size;

  @override
  void initState() {
    super.initState();
    _size = '0 B';
    _loadStorage();
  }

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
      });
    } catch (_) {}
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
            builder: (context, mode, _) => _SettingTile(
              icon: Icons.dark_mode_outlined,
              title: 'Giao diện',
              subtitle: mode == ThemeMode.dark ? 'Tối' : 'Sáng',
              trailing: Switch(
                value: mode == ThemeMode.dark,
                onChanged: (v) => ThemeStore.instance.mode.value = v
                    ? ThemeMode.dark
                    : ThemeMode.light,
              ),
            ),
          ),
          const Divider(height: 1),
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
          const Divider(height: 1),
          _SettingTile(
            icon: Icons.folder_outlined,
            title: 'Thư mục dữ liệu',
            subtitle: _storagePath ?? 'Đang đọc…',
          ),
          const Divider(height: 1),
          _SettingTile(
            icon: Icons.storage_outlined,
            title: 'Dung lượng đã dùng',
            subtitle: _size,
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
  final Widget? trailing;
  const _SettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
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
      trailing: trailing,
    );
  }
}

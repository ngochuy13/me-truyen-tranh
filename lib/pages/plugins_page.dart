import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Thông tin một nguồn (plugin/connector) có sẵn.
class MangaSourceInfo {
  final String id;
  final String label;
  final String host;
  final String description;
  const MangaSourceInfo({
    required this.id,
    required this.label,
    required this.host,
    required this.description,
  });
}

/// Danh sách nguồn truyện có sẵn. Hiện có 1 nguồn REST chạy được (MangaDex);
/// các nguồn scrape của app Electron gốc không port sang Flutter được.
const kSources = <MangaSourceInfo>[
  MangaSourceInfo(
    id: 'mangadex',
    label: 'MangaDex',
    host: 'api.mangadex.org',
    description: 'Kho truyện tranh quốc tế (REST), có bản lồng tiếng Việt.',
  ),
];

/// Màn Plugin — quản lý nguồn truyện (mirror app Electron cũ).
class PluginsPage extends StatelessWidget {
  const PluginsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.page),
        children: [
          Text('Plugin', style: theme.textTheme.headlineSmall),
          Text('Quản lý nguồn truyện',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: p.textSecondary)),
          const SizedBox(height: AppSpace.loose),
          for (final s in kSources) _SourceTile(source: s),
          const SizedBox(height: AppSpace.section),
          Text(
            'App Electron gốc có 60+ nguồn scrape (Node native). Trong bản '
            'Flutter này, nguồn là các REST API sạch — thêm nguồn mới chỉ cần '
            'khai thêm một MangaSourceInfo và một backend.',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: p.textFaint),
          ),
        ],
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  final MangaSourceInfo source;
  const _SourceTile({required this.source});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.normal),
      padding: const EdgeInsets.all(AppSpace.normal),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(AppControl.radius),
        border: Border.all(color: p.divider),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: p.accentWash,
            child: Icon(Icons.extension_outlined,
                size: 20, color: p.accentOnSurface),
          ),
          const SizedBox(width: AppSpace.normal),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(source.label, style: theme.textTheme.titleSmall),
                  const SizedBox(width: AppSpace.tight),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: p.online.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text('Đang dùng',
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: p.online)),
                  ),
                ]),
                const SizedBox(height: 2),
                Text(source.host, style: theme.textTheme.bodySmall),
                const SizedBox(height: 4),
                Text(source.description,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: p.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

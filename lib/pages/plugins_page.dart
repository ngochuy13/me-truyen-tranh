import 'package:flutter/material.dart';

import '../services/manga_api.dart';
import '../services/source/manga_source.dart';
import '../theme/tokens.dart';

/// Màn Plugin — quản lý nguồn truyện (mirror app Electron cũ).
class PluginsPage extends StatelessWidget {
  final MangaApi api;
  const PluginsPage({super.key, required this.api});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.page),
        children: [
          Text('Plugin', style: theme.textTheme.headlineSmall),
          Text(
            'Quản lý nguồn truyện',
            style: theme.textTheme.bodyMedium?.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: AppSpace.loose),
          ValueListenableBuilder<MangaSource>(
            valueListenable: api.sourceListenable,
            builder: (context, current, _) => Column(
              children: [
                for (final s in api.sources)
                  _SourceTile(source: s, active: s == current),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.section),
          Text(
            'App Electron gốc có 60+ nguồn scrape (Node native). Trong bản '
            'Flutter này chỉ nguồn REST đang chạy thật; các nguồn còn lại là '
            'đăng ký metadata để quản lý/ghi nhận lựa chọn.',
            style: theme.textTheme.bodySmall?.copyWith(color: p.textFaint),
          ),
        ],
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  final MangaSource source;
  final bool active;
  const _SourceTile({required this.source, required this.active});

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
        border: Border.all(color: active ? p.accent : p.divider),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: p.accentWash,
            child: Icon(
              Icons.extension_outlined,
              size: 20,
              color: p.accentOnSurface,
            ),
          ),
          const SizedBox(width: AppSpace.normal),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(source.label, style: theme.textTheme.titleSmall),
                    if (active) ...[
                      const SizedBox(width: AppSpace.tight),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: p.online.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Đang dùng',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: p.online,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(source.host, style: theme.textTheme.bodySmall),
                const SizedBox(height: 4),
                Text(
                  source.description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

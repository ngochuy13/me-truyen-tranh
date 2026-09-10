import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../theme/tokens.dart';
import 'manga_cover.dart';
import 'source_count_badge.dart';

/// Ô truyện trong danh sách: bìa trái + thông tin phải.
class MangaTile extends StatelessWidget {
  final Manga manga;
  final VoidCallback onTap;

  const MangaTile({super.key, required this.manga, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: [
        manga.title,
        if (manga.authors.isNotEmpty) manga.authors.join(', '),
        _statusLabel(manga),
        if (manga.genres.isNotEmpty) manga.genres.take(3).join(', '),
      ].join('. '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppControl.radius),
        hoverColor: context.surface.hoverFill,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.loose,
            vertical: AppSpace.normal,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: AppControl.coverWidth,
                height: AppControl.coverHeight,
                child: MangaCover(url: manga.coverUrl, sourceId: manga.sourceId),
              ),
              const SizedBox(width: AppSpace.loose),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      manga.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    if (manga.authors.isNotEmpty ||
                        manga.sourceCount > 1) ...[
                      const SizedBox(height: AppSpace.xs),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              manga.authors.join(', '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          if (manga.sourceCount > 1) ...[
                            const SizedBox(width: AppSpace.tight),
                            SourceCountBadge(count: manga.sourceCount),
                          ],
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpace.normal),
                    Wrap(
                      spacing: AppSpace.tight,
                      runSpacing: AppSpace.xs,
                      children: [
                        _MetaChip(
                          icon: Icons.auto_stories_outlined,
                          text: _statusLabel(manga),
                        ),
                        if (manga.year != null)
                          _MetaChip(
                            icon: Icons.calendar_today_outlined,
                            text: '${manga.year}',
                          ),
                      ],
                    ),
                    if (manga.genres.isNotEmpty) ...[
                      const SizedBox(height: AppSpace.normal),
                      Text(
                        manga.genres.take(4).join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.textFaint,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _statusLabel(Manga m) {
    switch (m.status) {
      case 'ongoing':
        return 'Đang ra';
      case 'completed':
        return 'Hoàn thành';
      case 'hiatus':
        return 'Tạm ngưng';
      case 'cancelled':
        return 'Đã hủy';
      default:
        return m.latestChapter != null ? 'Ch.${m.latestChapter}' : 'Truyện';
    }
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MetaChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(AppControl.pillRadius),
        border: Border.all(color: p.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: p.textSecondary),
          const SizedBox(width: 4),
          Text(text, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../theme/tokens.dart';
import 'glass_card.dart';
import 'manga_cover.dart';

/// Thẻ truyện dạng dọc (bìa trên, thông tin dưới) — dùng cho lưới desktop,
/// mirror `StoryPosterCard` của me-truyen-chu.
class MangaPosterCard extends StatelessWidget {
  final Manga manga;
  final VoidCallback onTap;
  const MangaPosterCard({super.key, required this.manga, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      onTap: onTap,
      isInset: false,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Bìa tỉ lệ cố định 3:4 -> mọi thẻ cùng chiều cao ảnh, không nhấp nhô.
          // GlassCard (repo tranh chưa có `clip`) chia viewport bằng bo tròn ở
          // đúng đầu bìa — bo riêng phía trên để góc vuông của ảnh không lòi ra.
          AspectRatio(
            aspectRatio: 3 / 4,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppControl.radius),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MangaCover(
                    url: manga.coverUrl,
                    width: double.infinity,
                    height: double.infinity,
                    radius: 0,
                  ),
                  if (_statusLabel.isNotEmpty)
                    Positioned(
                      left: AppSpace.tight,
                      top: AppSpace.tight,
                      child: _StatusPill(text: _statusLabel),
                    ),
                ],
              ),
            ),
          ),
          // Phần chữ co giãn để lấp phần cao còn lại của ô lưới (không tràn).
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.normal,
                AppSpace.tight,
                AppSpace.normal,
                AppSpace.normal,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    manga.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  if (manga.authors.isNotEmpty) ...[
                    Text(
                      manga.authors.join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.palette.textFaint,
                      ),
                    ),
                    const Spacer(),
                  ] else
                    const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String get _statusLabel {
    switch (manga.status) {
      case 'ongoing':
        return 'Đang ra';
      case 'completed':
        return 'Hoàn thành';
      case 'hiatus':
        return 'Tạm ngưng';
      case 'cancelled':
        return 'Đã hủy';
      default:
        return '';
    }
  }
}

class _StatusPill extends StatelessWidget {
  final String text;
  const _StatusPill({required this.text});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final done = text == 'Hoàn thành';
    final bg = done ? p.online.withValues(alpha: 0.15) : p.accentWash;
    final fg = done ? p.online : p.accent;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.tight,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

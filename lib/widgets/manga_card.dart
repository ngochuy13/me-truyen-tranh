import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../theme/tokens.dart';
import 'glass_card.dart';
import 'manga_cover.dart';
import 'source_count_badge.dart';

/// Thẻ truyện dạng dọc (bìa trên, thông tin dưới) — dùng cho lưới desktop,
/// mirror `StoryPosterCard` của me-truyen-chu.
class MangaPosterCard extends StatelessWidget {
  final Manga manga;
  final VoidCallback onTap;
  const MangaPosterCard({super.key, required this.manga, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Semantics(
      button: true,
      label: _semanticLabel,
      excludeSemantics: true,
      child: GlassCard(
        onTap: onTap,
        isInset: false,
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bìa tỉ lệ cố định 3:4 -> mọi thẻ cùng chiều cao ảnh, không nhấp nhô.
            // Không cần ClipRRect ở đây: GlassCard clip antiAlias theo bo góc của
            // chính nó, nên góc vuông của ảnh không lòi ra.
            AspectRatio(
              aspectRatio: 3 / 4,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MangaCover(
                    url: manga.coverUrl,
                    sourceId: manga.sourceId,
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
                  if (manga.sourceCount > 1)
                    Positioned(
                      right: AppSpace.tight,
                      top: AppSpace.tight,
                      child: SourceCountBadge(
                        count: manga.sourceCount,
                        onCover: true,
                      ),
                    ),
                ],
              ),
            ),
            // Phần chữ xếp gọn ngay dưới bìa theo chiều cao tự nhiên; khoảng
            // trống còn lại của ô lưới nằm đều phía dưới chứ không lơ lửng giữa
            // chữ (trước đây Spacer() đẩy authors xuống đáy tạo lệch).
            //
            // Số dòng cắt theo chiều cao **thật sự còn lại**, không theo một con
            // số đoán trước: ô lưới 2 cột trên điện thoại hẹp hơn ô desktop nhiều,
            // nhồi đủ bốn dòng vào đó là chữ tràn đáy thẻ.
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) {
                  final room = c.maxHeight;
                  final showGenres = room >= 108 && manga.genres.isNotEmpty;
                  final showMeta = room >= 86;
                  final showChapter = room >= 64 && _chapterLabel != null;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.normal,
                      AppSpace.tight,
                      AppSpace.normal,
                      AppSpace.normal,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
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
                        // Dòng "Chương X" — điểm nhấn khớp tab "Mới cập nhật".
                        if (showChapter) ...[
                          const SizedBox(height: AppSpace.xs),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_stories_outlined,
                                size: 13,
                                color: p.accentOnSurface,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  _chapterLabel!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: p.accentOnSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (showMeta && _meta(context) != null) ...[
                          const SizedBox(height: AppSpace.xs),
                          _meta(context)!,
                        ],
                        if (showGenres) ...[
                          const SizedBox(height: AppSpace.xs),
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
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Trình đọc màn hình chỉ đọc được **một** chuỗi cho cả thẻ: gộp tên, tình
  /// trạng và chương mới nhất, bỏ phần trang trí (icon sao, dấu chấm giữa thể
  /// loại) vì đọc lên không thành câu.
  String get _semanticLabel => [
    manga.title,
    if (_statusLabel.isNotEmpty) _statusLabel,
    if (_chapterLabel != null) 'mới nhất $_chapterLabel',
    if (manga.genres.isNotEmpty) manga.genres.take(3).join(', '),
  ].join('. ');

  /// Nhãn chương mới nhất, tránh "Chương Chương": nguồn scrape (TruyenQQ) trả
  /// [latestChapter] đã kèm sẵn "Chương", nguồn REST (MangaDex) chỉ trả số trần
  /// — nối tiền tố vô điều kiện thì lặp chữ. Mirror `Chapter.label`.
  String? get _chapterLabel {
    final t = manga.latestChapter?.trim() ?? '';
    if (t.isEmpty) return null;
    final lower = t.toLowerCase();
    if (lower.startsWith('chương') || lower.startsWith('chapter')) return t;
    return 'Chương $t';
  }

  /// Một dòng meta có dữ liệu, ưu tiên rating → lượt theo dõi → năm. Chọn đúng
  /// một để không nhồi mấy dòng nhỏ làm card cao.
  Widget? _meta(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final style = theme.textTheme.labelSmall?.copyWith(color: p.textSecondary);
    if (manga.rating > 0) {
      return _metaRow(
        context,
        icon: Icons.star_rounded,
        iconColor: p.warn,
        text: manga.rating.toStringAsFixed(1),
        style: style,
      );
    }
    if (manga.followCount > 0) {
      return _metaRow(
        context,
        icon: Icons.favorite_outline,
        text: _compactCount(manga.followCount),
        style: style,
      );
    }
    final year = manga.year;
    if (year != null) {
      return _metaRow(
        context,
        icon: Icons.calendar_today_outlined,
        text: '$year',
        style: style,
      );
    }
    return null;
  }

  Widget _metaRow(
    BuildContext context, {
    required IconData icon,
    required String text,
    required TextStyle? style,
    Color? iconColor,
  }) {
    final p = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: iconColor ?? p.textSecondary),
        const SizedBox(width: 4),
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
      ],
    );
  }

  /// Số lượt theo dõi gọn: 1234 -> "1.2K", 12345 -> "12.3K".
  String _compactCount(int n) {
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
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
        borderRadius: BorderRadius.circular(AppControl.menuRadius),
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

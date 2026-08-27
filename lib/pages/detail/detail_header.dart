import 'package:flutter/material.dart';

import '../../models/manga.dart';
import '../../services/manga_api.dart';
import '../../theme/tokens.dart';
import '../../widgets/manga_cover.dart';

/// Header màn Chi tiết truyện: bìa + title + tác giả + thống kê + thể loại.
class DetailHeader extends StatefulWidget {
  final Manga manga;
  final MangaApi api;
  const DetailHeader({super.key, required this.manga, required this.api});

  @override
  State<DetailHeader> createState() => _DetailHeaderState();
}

class _DetailHeaderState extends State<DetailHeader> {
  (int, double)? _stats;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    if (widget.manga.id.isEmpty) return;
    try {
      final stats = await widget.api.fetchStats(widget.manga.id);
      if (!mounted) return;
      setState(() => _stats = stats);
    } catch (_) {
      // Mạng lỗi: giữ header là `null stats` (map về 0) thay vì để unhandled
      // async crash màn chi tiết — thống kê là phụ, không đáng chặn trang.
      // Vuốt/làm mới sẽ nạp lại.
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.manga;
    final p = context.palette;
    final theme = Theme.of(context);
    final (follows, rating) = _stats ?? (0, 0.0);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: AppControl.coverWidth * 0.9,
          child: AspectRatio(
            aspectRatio: 0.72,
            child: MangaCover(url: m.coverUrl, width: double.infinity),
          ),
        ),
        const SizedBox(width: AppSpace.loose),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(m.title, style: theme.textTheme.titleLarge),
              if (m.authors.isNotEmpty) ...[
                const SizedBox(height: AppSpace.xs),
                Text(m.authors.join(', '), style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: AppSpace.normal),
              Wrap(
                spacing: AppSpace.tight,
                runSpacing: AppSpace.xs,
                children: [
                  if (rating > 0)
                    DetailStat(
                      icon: Icons.star_rounded,
                      label: rating.toStringAsFixed(1),
                    ),
                  if (follows > 0)
                    DetailStat(icon: Icons.favorite_outline, label: '$follows'),
                  DetailStat(
                    icon: Icons.menu_book_outlined,
                    label: _statusText(m.status),
                  ),
                ],
              ),
              if (m.genres.isNotEmpty) ...[
                const SizedBox(height: AppSpace.normal),
                Text(
                  m.genres.join(' • '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textFaint,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _statusText(String s) {
    switch (s) {
      case 'ongoing':
        return 'Đang ra';
      case 'completed':
        return 'Hoàn thành';
      case 'hiatus':
        return 'Tạm ngưng';
      default:
        return s.isNotEmpty ? s : 'Truyện';
    }
  }
}

/// Một thống kê dạng icon + nhãn trong header truyện.
class DetailStat extends StatelessWidget {
  final IconData icon;
  final String label;
  const DetailStat({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: p.accentOnSurface),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

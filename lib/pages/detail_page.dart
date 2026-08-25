import 'package:flutter/material.dart';

import '../models/chapter.dart';
import '../models/manga.dart';
import '../services/manga_api.dart';
import '../theme/tokens.dart';
import '../widgets/manga_cover.dart';
import '../widgets/status_views.dart';
import 'reader_page.dart';

class DetailPage extends StatefulWidget {
  final MangaApi api;
  final String mangaId;
  const DetailPage({super.key, required this.api, required this.mangaId});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  Manga? _manga;
  bool _loading = true;
  String? _error;
  bool _expanded = false;

  List<Chapter> _chapters = [];
  bool _chaptersLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final [manga, chapters] = await Future.wait(
        [widget.api.fetchMangaDetail(widget.mangaId),
         widget.api.fetchChapters(widget.mangaId)],
      );
      if (!mounted) return;
      setState(() {
        _manga = manga;
        _chapters = chapters;
        _loading = false;
        _chaptersLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _chaptersLoading = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: LoadingView());
    if (_error != null || _manga == null) {
      return Scaffold(
        body: ErrorView(message: _error ?? 'Không tải được truyện.', onRetry: _load),
      );
    }
    final m = _manga!;
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.page),
        children: [
          _Header(manga: m, api: widget.api),
          const SizedBox(height: AppSpace.loose),
          _Description(
            text: m.description,
            expanded: _expanded,
            onToggle: () => setState(() => _expanded = !_expanded),
          ),
          const SizedBox(height: AppSpace.section),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Chương (${_chapters.length})',
                  style: Theme.of(context).textTheme.titleMedium),
              OutlinedButton.icon(
                onPressed: _chapters.isEmpty
                    ? null
                    : () => _openReader(_chapters.first),
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Đọc từ đầu'),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.tight),
          if (_chaptersLoading)
            const Padding(
              padding: EdgeInsets.all(AppSpace.section),
              child: LoadingView(),
            )
          else if (_chapters.isEmpty)
            const EmptyView(
              icon: Icons.menu_book_outlined,
              message: 'Chưa có chương nào cho ngôn ngữ này.',
            )
          else
            ..._chapters.map((c) => _ChapterTile(
                  chapter: c,
                  onTap: () => _openReader(c),
                )),
        ],
      ),
    );
  }

  void _openReader(Chapter chapter) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderPage(
          api: widget.api,
          mangaId: widget.mangaId,
          mangaTitle: _manga?.title ?? '',
          chapters: _chapters,
          initialIndex: _chapters.indexOf(chapter),
        ),
      ),
    );
  }
}

class _Header extends StatefulWidget {
  final Manga manga;
  final MangaApi api;
  const _Header({required this.manga, required this.api});

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  (int, double)? _stats;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    if (widget.manga.id.isEmpty) return;
    if (widget.manga.id.isEmpty) return;
    final stats = await widget.api.fetchStats(widget.manga.id);
    if (!mounted) return;
    setState(() => _stats = stats);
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
          width: AppControl.coverWidth,
          child: AspectRatio(
            aspectRatio: AppControl.coverWidth / AppControl.heroCoverHeight,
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
                Text(m.authors.join(', '),
                    style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: AppSpace.normal),
              Wrap(
                spacing: AppSpace.tight,
                runSpacing: AppSpace.xs,
                children: [
                  if (follows > 0)
                    _Stat(icon: Icons.star_rounded, label: rating.toStringAsFixed(1)),
                  if (rating > 0)
                    _Stat(icon: Icons.favorite_outline, label: '$follows'),
                  _Stat(icon: Icons.menu_book_outlined, label: _statusText(m.status)),
                ],
              ),
              if (m.genres.isNotEmpty) ...[
                const SizedBox(height: AppSpace.normal),
                Text(m.genres.join(' • '),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: p.textFaint)),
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

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Stat({required this.icon, required this.label});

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

class _Description extends StatelessWidget {
  final String text;
  final bool expanded;
  final VoidCallback onToggle;
  const _Description({
    required this.text,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (text.isEmpty) return const SizedBox.shrink();
    final maxLines = expanded ? null : 4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          maxLines: maxLines,
          overflow: maxLines == null ? null : TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpace.xs),
        TextButton(
          onPressed: onToggle,
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(expanded ? 'Thu gọn' : 'Xem thêm'),
        ),
      ],
    );
  }
}

class _ChapterTile extends StatelessWidget {
  final Chapter chapter;
  final VoidCallback onTap;
  const _ChapterTile({required this.chapter, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppControl.radius),
      hoverColor: context.surface.hoverFill,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.normal),
        child: Row(
          children: [
            Icon(Icons.menu_book_outlined,
                size: 18, color: p.textSecondary),
            const SizedBox(width: AppSpace.normal),
            Expanded(
              child: Text(chapter.display, style: theme.textTheme.bodyMedium),
            ),
            if (chapter.pageCount > 0)
              Text('${chapter.pageCount} tr',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: p.textFaint)),
            const SizedBox(width: AppSpace.tight),
            Icon(Icons.chevron_right, color: p.textFaint),
          ],
        ),
      ),
    );
  }
}

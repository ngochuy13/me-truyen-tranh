import 'package:flutter/material.dart';

import '../models/chapter.dart';
import '../models/manga.dart';
import '../services/download/download_manager.dart';
import '../services/manga_api.dart';
import '../services/storage/library_store.dart';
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
      final (manga, chapters) = await (
        widget.api.fetchMangaDetail(widget.mangaId),
        widget.api.fetchChapters(widget.mangaId),
      ).wait;
      if (!mounted) return;
      setState(() {
        _manga = manga;
        _chapters = chapters;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _downloadChapter(Chapter c) async {
    final manga = _manga;
    if (manga == null) return;
    final dm = DownloadManager.instance;
    if (dm.isDownloaded(manga.id, c.id)) return;
    try {
      final pages = await widget.api.fetchChapterPages(c.id);
      await dm.enqueue(manga: manga, chapter: c, pages: pages);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Không tải được chương: $e')));
      }
    }
  }

  Future<void> _downloadAll() async {
    final manga = _manga;
    if (manga == null) return;
    // `.toList()` không phải cho đẹp: `where` lười, mà `isDownloaded` đổi ngay
    // trong lúc lặp -> iterable co lại giữa chừng và nhảy cóc mất chương.
    final add = _chapters
        .where((c) => !DownloadManager.instance.isDownloaded(manga.id, c.id))
        .toList();
    final done = _chapters.length - add.length;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Bắt đầu tải ${add.length} chương ($done đã có).'),
      ),
    );
    for (final c in add) {
      await _downloadChapter(c);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: LoadingView());
    if (_error != null || _manga == null) {
      return Scaffold(
        body: ErrorView(
          message: _error ?? 'Không tải được truyện.',
          onRetry: _load,
        ),
      );
    }
    final m = _manga!;
    return ListenableBuilder(
      listenable: Listenable.merge([
        DownloadManager.instance,
        LibraryStore.instance,
      ]),
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Chi tiết'),
          actions: [
            IconButton(
              tooltip: LibraryStore.instance.isFollowed(m.id)
                  ? 'Bỏ theo dõi'
                  : 'Theo dõi',
              icon: Icon(
                LibraryStore.instance.isFollowed(m.id)
                    ? Icons.favorite
                    : Icons.favorite_border,
                color: LibraryStore.instance.isFollowed(m.id)
                    ? Colors.redAccent
                    : null,
              ),
              onPressed: () => LibraryStore.instance.toggle(m),
            ),
            IconButton(
              tooltip: 'Tải tất cả chương',
              icon: const Icon(Icons.download_outlined),
              onPressed: _chapters.isEmpty ? null : _downloadAll,
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(AppSpace.page),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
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
                      Text(
                        'Chương (${_chapters.length})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      // Trong SliverList width là unconstrained (infinity); bọc
                      // button để nó không bị ép giãn hết → tránh
                      // "BoxConstraints forces an infinite width" làm body đen.
                      Flexible(
                        child: OutlinedButton.icon(
                          onPressed: _chapters.isEmpty
                              ? null
                              : () => _openReader(_chapters.first),
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: const Text('Đọc từ đầu'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.tight),
                ]),
              ),
            ),
            if (_chapters.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyView(
                  icon: Icons.menu_book_outlined,
                  message: 'Chưa có chương nào cho ngôn ngữ này.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  0,
                  AppSpace.page,
                  AppSpace.loose,
                ),
                sliver: SliverList.builder(
                  itemCount: _chapters.length,
                  itemBuilder: (context, i) => _ChapterTile(
                    label: _chapters[i].label(i),
                    chapter: _chapters[i],
                    downloaded: DownloadManager.instance.isDownloaded(
                      m.id,
                      _chapters[i].id,
                    ),
                    onTap: () => _openReader(_chapters[i]),
                    onDownload: () => _downloadChapter(_chapters[i]),
                    onRemove: () =>
                        DownloadManager.instance.remove(m.id, _chapters[i].id),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openReader(Chapter chapter) {
    final manga = _manga;
    if (manga == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderPage(
          api: widget.api,
          manga: manga,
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
                    _Stat(
                      icon: Icons.star_rounded,
                      label: rating.toStringAsFixed(1),
                    ),
                  if (follows > 0)
                    _Stat(icon: Icons.favorite_outline, label: '$follows'),
                  _Stat(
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
  final String label;
  final bool downloaded;
  final VoidCallback onTap;
  final VoidCallback onDownload;
  final VoidCallback onRemove;
  const _ChapterTile({
    required this.chapter,
    required this.label,
    required this.downloaded,
    required this.onTap,
    required this.onDownload,
    required this.onRemove,
  });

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
            Icon(
              downloaded ? Icons.check_circle : Icons.menu_book_outlined,
              size: 18,
              color: downloaded ? Colors.green : p.textSecondary,
            ),
            const SizedBox(width: AppSpace.normal),
            Expanded(
              child: Text(label, style: theme.textTheme.bodyMedium),
            ),
            if (chapter.pageCount > 0)
              Text(
                '${chapter.pageCount} tr',
                style: theme.textTheme.bodySmall?.copyWith(color: p.textFaint),
              ),
            IconButton(
              tooltip: downloaded ? 'Xoá khỏi máy' : 'Tải chương',
              icon: Icon(
                downloaded ? Icons.delete_outline : Icons.download_outlined,
                size: 20,
              ),
              onPressed: downloaded ? onRemove : onDownload,
            ),
          ],
        ),
      ),
    );
  }
}

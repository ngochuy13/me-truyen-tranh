import 'package:flutter/material.dart';

import '../models/chapter.dart';
import '../models/manga.dart';
import '../services/download/download_manager.dart';
import '../services/manga_api.dart';
import '../services/storage/library_store.dart';
import '../theme/tokens.dart';
import '../widgets/status_views.dart';
import 'detail/detail_chapter_tile.dart';
import 'detail/detail_description.dart';
import 'detail/detail_header.dart';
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
                  DetailHeader(manga: m, api: widget.api),
                  const SizedBox(height: AppSpace.loose),
                  DetailDescription(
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
                  itemBuilder: (context, i) => DetailChapterTile(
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

import 'package:flutter/material.dart';

import '../models/chapter.dart';
import '../models/manga.dart';
import '../services/download/download_manager.dart';
import '../services/manga_api.dart';
import '../services/storage/history_store.dart';
import '../services/storage/library_store.dart';
import '../theme/tokens.dart';
import '../utils/responsive.dart';
import '../widgets/detail_read_bar.dart';
import '../widgets/related_stories.dart';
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
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.expanded;
    final actions = <Widget>[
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
    ];
    return ListenableBuilder(
      listenable: Listenable.merge([
        DownloadManager.instance,
        LibraryStore.instance,
        HistoryStore.instance,
      ]),
      builder: (context, _) =>
          wide ? _buildWide(m, actions) : _buildNarrow(m, actions),
    );
  }

  /// Desktop: bố cục 2 cột — thông tin trái | danh sách chương phải (mirror
  /// `detail_view.dart` của chu).
  Widget _buildWide(Manga m, List<Widget> actions) {
    return Scaffold(
      appBar: AppBar(
        title: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: actions,
      ),
      bottomNavigationBar: DetailReadBar(
        manga: m,
        chapterCount: _chapters.length,
        loading: _loading,
        onContinue: (entry) => _openFromHistory(entry),
        onReadFromStart: _chapters.isEmpty ? null : _readFromStart,
      ),
      body: ContentWidth(
        maxWidth: 1400,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: 420, child: _leftPane(m)),
            const VerticalDivider(width: 1),
            Expanded(child: _rightPane(m)),
          ],
        ),
      ),
    );
  }

  Widget _leftPane(Manga m) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpace.loose),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailHeader(manga: m, api: widget.api),
          const SizedBox(height: AppSpace.loose),
          DetailDescription(
            text: m.description,
            expanded: _expanded,
            onToggle: () => setState(() => _expanded = !_expanded),
          ),
          if (m.authorId != null) ...[
            const SizedBox(height: AppSpace.section),
            RelatedStories(
              title: 'Cùng tác giả',
              load: () => widget.api.fetchMangaByAuthor(m.authorId!),
              excludeId: m.id,
              onTap: (related) => _openDetail(related),
            ),
          ],
        ],
      ),
    );
  }

  Widget _rightPane(Manga m) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.loose,
            AppSpace.loose,
            AppSpace.loose,
            AppSpace.tight,
          ),
          child: Text(
            'Chương (${_chapters.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Expanded(
          child: _chapters.isEmpty
              ? const EmptyView(
                  icon: Icons.menu_book_outlined,
                  message: 'Chưa có chương nào cho ngôn ngữ này.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.loose,
                    0,
                    AppSpace.loose,
                    AppSpace.loose,
                  ),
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
    );
  }

  /// Điện thoại: một cột cuộn dọc, canh giữa trong [ContentWidth].
  Widget _buildNarrow(Manga m, List<Widget> actions) {
    return Scaffold(
      bottomNavigationBar: DetailReadBar(
        manga: m,
        chapterCount: _chapters.length,
        loading: _loading,
        onContinue: (entry) => _openFromHistory(entry),
        onReadFromStart: _chapters.isEmpty ? null : _readFromStart,
      ),
      appBar: AppBar(title: const Text('Chi tiết'), actions: actions),
      body: ContentWidth(
        maxWidth: 920,
        child: CustomScrollView(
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
                  Text(
                    'Chương (${_chapters.length})',
                    style: Theme.of(context).textTheme.titleMedium,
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
            if (m.authorId != null)
              SliverToBoxAdapter(
                child: RelatedStories(
                  title: 'Cùng tác giả',
                  load: () => widget.api.fetchMangaByAuthor(m.authorId!),
                  excludeId: m.id,
                  onTap: (related) => _openDetail(related),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openDetail(Manga related) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailPage(api: widget.api, mangaId: related.id),
      ),
    );
  }

  void _readFromStart() {
    if (_chapters.isEmpty) return;
    _openReader(_chapters.first);
  }

  Future<void> _openFromHistory(HistoryEntry entry) async {
    if (_chapters.isEmpty) return;
    final manga = _manga;
    if (manga == null) return;
    // Index lưu trong lịch sử chỉ đúng với danh sách LÚC ĐÓ: nguồn ra thêm
    // chương thì mọi index xê dịch — tìm theo id trước, index chỉ là phương án
    // cuối (cùng kỹ thuật như LibraryPage).
    final byId = _chapters.indexWhere((c) => c.id == entry.chapterId);
    final idx = byId >= 0
        ? byId
        : entry.chapterIndex.clamp(0, _chapters.length - 1);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderPage(
          api: widget.api,
          manga: manga,
          chapters: _chapters,
          initialIndex: idx,
          initialPage: entry.pageIndex,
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

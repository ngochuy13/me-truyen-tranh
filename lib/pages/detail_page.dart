import 'package:flutter/material.dart';

import '../models/chapter.dart';
import '../models/manga.dart';
import '../services/download/download_manager.dart';
import '../services/manga_api.dart';
import '../services/source/manga_source.dart';
import '../services/storage/history_store.dart';
import '../services/storage/library_store.dart';
import '../theme/tokens.dart';
import '../utils/responsive.dart';
import '../widgets/detail_read_bar.dart';
import '../widgets/pill_choice.dart';
import '../widgets/related_stories.dart';
import '../widgets/skeleton.dart';
import '../widgets/mirror_source_bar.dart';
import '../widgets/status_views.dart';
import 'detail/detail_chapter_tile.dart';
import 'detail/detail_description.dart';
import 'detail/detail_header.dart';
import 'genre_page.dart';
import 'reader_page.dart';

class DetailPage extends StatefulWidget {
  final MangaApi api;
  final String mangaId;

  /// Nguồn mà truyện này thuộc về — **không nhất thiết là nguồn đang chọn**,
  /// vì trang chủ gom mọi nguồn đang bật. `null` = nguồn đang chọn (đường
  /// một-nguồn cũ: tủ truyện, lịch sử đọc).
  final MangaSource? source;

  /// Các bản cùng truyện ở nguồn khác (`Manga.mirrors`), để dải chọn nguồn
  /// hiện ngay chứ không phải đợi tải chi tiết xong.
  final List<Manga> mirrors;

  const DetailPage({
    super.key,
    required this.api,
    required this.mangaId,
    this.source,
    this.mirrors = const [],
  });

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  Manga? _manga;
  bool _loading = true;
  String? _error;
  bool _expanded = false;

  List<Chapter> _chapters = [];

  /// Chương mới nhất lên đầu. Truyện dài vài trăm chương thì người đang theo
  /// dõi cần chương mới; người mới bắt đầu cần chương 1 — không thứ tự nào
  /// đúng cho cả hai, nên để đổi được.
  bool _newestFirst = false;

  /// Lọc chương theo số/tên. Danh sách 500 chương mà chỉ có cuộn thì tìm
  /// "chương 213" là vuốt cả phút.
  final TextEditingController _chapterFilter = TextEditingController();
  String _filter = '';

  /// Đã cuộn qua khỏi header hay chưa. Tên truyện chỉ lên thanh trên **sau
  /// khi** tiêu đề thật trôi khỏi màn — hiện cả hai cùng lúc là bắt người đọc
  /// đọc tên truyện hai lần trên một khung hình.
  final ScrollController _scroll = ScrollController();
  bool _titleInBar = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _chapterFilter.dispose();
    super.dispose();
  }

  void _onScroll() {
    // 120 ≈ chiều cao bìa header; chỉ đổi state khi vượt ngưỡng để không
    // setState theo từng pixel cuộn.
    final show = _scroll.hasClients && _scroll.offset > 120;
    if (show != _titleInBar) setState(() => _titleInBar = show);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final (manga, chapters) = await (
        widget.api.fetchMangaDetail(widget.mangaId, from: widget.source),
        widget.api.fetchChapters(widget.mangaId, from: widget.source),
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
      final pages = await widget.api.fetchChapterPages(c.id, from: widget.source);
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
    if (add.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mọi chương đã có sẵn ngoại tuyến.')),
      );
      return;
    }
    // Hàng chục chương là hàng trăm MB và nhiều phút mạng — hỏi trước, đừng để
    // một cú chạm nhầm ngốn hết dung lượng máy.
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tải tất cả chương?'),
        content: Text(
          'Sẽ tải ${add.length} chương chưa có '
          '(${_chapters.length - add.length} chương đã tải).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tải'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Bắt đầu tải ${add.length} chương.')),
    );
    for (final c in add) {
      await _downloadChapter(c);
    }
  }

  /// Chương theo đúng thứ tự đang hiển thị, kèm **vị trí gốc** trong
  /// `_chapters` — nhãn "Chương N" và việc mở reader đều tính theo vị trí gốc,
  /// đảo chiều hiển thị không được làm lệch hai thứ đó.
  List<(int, Chapter)> get _visibleChapters {
    final q = _filter.trim().toLowerCase();
    var items = <(int, Chapter)>[
      for (var i = 0; i < _chapters.length; i++) (i, _chapters[i]),
    ];
    if (q.isNotEmpty) {
      items = items
          .where((e) => e.$2.label(e.$1).toLowerCase().contains(q))
          .toList();
    }
    if (_newestFirst) items = items.reversed.toList();
    return items;
  }

  double get _gutter =>
      Breakpoints.isWide(context) ? AppSpace.page : AppSpace.loose;

  @override
  Widget build(BuildContext context) {
    // Cả lúc tải lẫn lúc lỗi đều phải có AppBar: không có nó thì trên điện
    // thoại người dùng kẹt lại màn trắng, không còn nút quay lại nào.
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Đang tải…')),
        body: const DetailSkeleton(),
      );
    }
    if (_manga == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chi tiết')),
        body: ErrorView(
          message: _error ?? 'Không tải được truyện.',
          onRetry: _load,
        ),
      );
    }
    final m = _manga!;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.expanded;
    final actions = <Widget>[
      _FollowButton(manga: m, onToggle: () => _toggleFollow(m)),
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

  /// Id nguồn của trang này.
  String get _sourceId => widget.source?.id ?? widget.api.source.id;

  /// Dải chọn nguồn khi truyện có mặt ở nhiều nguồn. Danh sách bản trùng đến
  /// từ thẻ gộp ở trang chủ (`Manga.mirrors`), không phải từ backend — nên gắn
  /// lại vào bản đang xem trước khi đưa cho dải.
  Widget _sourceBar(Manga m) => MirrorSourceBar(
    manga: m.withOrigin(_sourceId, mirrors: widget.mirrors),
    onPick: _openMirror,
  );

  /// Đọc đúng truyện này nhưng ở **nguồn khác**.
  ///
  /// `pushReplacement` chứ không `push`: đổi qua lại vài nguồn rồi bấm quay lại
  /// mà phải bấm năm lần mới thoát được trang truyện là hỏng điều hướng.
  void _openMirror(Manga picked) {
    final current = _manga;
    final siblings = <Manga>[
      if (current != null) current.withOrigin(_sourceId),
      for (final other in widget.mirrors)
        if (other.sourceId != picked.sourceId) other,
    ];
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => DetailPage(
          api: widget.api,
          mangaId: picked.id,
          source: SourceRegistry.byId(picked.sourceId),
          mirrors: siblings,
        ),
      ),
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
          // Băng "tải lại hỏng" — trang vẫn dùng được, chỉ là dữ liệu có thể cũ.
          if (_error != null) ...[
            _StaleBanner(error: _error!, onRetry: _load),
            const SizedBox(height: AppSpace.loose),
          ],
          DetailHeader(manga: m, api: widget.api, onGenreTap: _openGenre),
          _sourceBar(m),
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
              load: () =>
                  widget.api.fetchMangaByAuthor(m.authorId!, from: widget.source),
              excludeId: m.id,
              onTap: (related) => _openDetail(related),
            ),
          ],
        ],
      ),
    );
  }

  /// Cột phải (desktop): cùng bộ công cụ chương như màn hẹp — đảo thứ tự và ô
  /// lọc, để danh sách vài trăm chương trên desktop cũng tra được.
  Widget _rightPane(Manga m) {
    final visible = _visibleChapters;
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
          child: _chapterTools(visible.length),
        ),
        Expanded(
          child: _chapters.isEmpty
              ? const EmptyView(
                  icon: Icons.menu_book_outlined,
                  message: 'Chưa có chương nào cho ngôn ngữ này.',
                )
              : visible.isEmpty
              ? EmptyView(
                  icon: Icons.search_off_rounded,
                  message: 'Không có chương nào khớp \u201C$_filter\u201D.',
                  action: TextButton.icon(
                    onPressed: () {
                      _chapterFilter.clear();
                      setState(() => _filter = '');
                    },
                    icon: const Icon(Icons.close_rounded),
                    label: const Text('Xoá lọc'),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.loose,
                    0,
                    AppSpace.loose,
                    AppSpace.loose,
                  ),
                  itemCount: visible.length,
                  itemBuilder: (context, i) {
                    final (orig, chapter) = visible[i];
                    return DetailChapterTile(
                      label: chapter.label(orig),
                      chapter: chapter,
                      downloaded: DownloadManager.instance.isDownloaded(
                        m.id,
                        chapter.id,
                      ),
                      onTap: () => _openReader(chapter),
                      onDownload: () => _downloadChapter(chapter),
                      onRemove: () =>
                          DownloadManager.instance.remove(m.id, chapter.id),
                    );
                  },
                ),
        ),
      ],
    );
  }

  /// Điện thoại: một cột cuộn dọc — tiêu đề trôi lên AppBar khi cuộn qua đầu
  /// trang, để lúc đã lướt sâu vẫn biết mình đang ở truyện nào.
  Widget _buildNarrow(Manga m, List<Widget> actions) {
    return Scaffold(
      bottomNavigationBar: DetailReadBar(
        manga: m,
        chapterCount: _chapters.length,
        loading: _loading,
        onContinue: (entry) => _openFromHistory(entry),
        onReadFromStart: _chapters.isEmpty ? null : _readFromStart,
      ),
      appBar: AppBar(
        title: AnimatedSwitcher(
          duration: AppMotion.swap,
          child: _titleInBar
              ? Text(
                  m.title,
                  key: const ValueKey('detail-title-scrolled'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              : const Text('Chi tiết', key: ValueKey('detail-title')),
        ),
        actions: actions,
      ),
      body: _buildBody(m),
    );
  }

  Widget _buildBody(Manga m) {
    final gutter = _gutter;
    final visible = _visibleChapters;
    return ContentWidth(
      maxWidth: 1000,
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              gutter,
              AppSpace.loose,
              gutter,
              AppSpace.tight,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Lượt tải lại hỏng nhưng vẫn còn dữ liệu cũ: nói ra ngay trên
                // đầu trang, đừng để người dùng tưởng truyện không còn chương
                // mới hoặc danh sách vừa dừng.
                if (_error != null) ...[
                  _StaleBanner(error: _error!, onRetry: _load),
                  const SizedBox(height: AppSpace.normal),
                ],
                DetailHeader(manga: m, api: widget.api, onGenreTap: _openGenre),
                _sourceBar(m),
                const SizedBox(height: AppSpace.loose),
                DetailDescription(
                  text: m.description,
                  expanded: _expanded,
                  onToggle: () => setState(() => _expanded = !_expanded),
                ),
                const SizedBox(height: AppSpace.section),
                _chapterTools(visible.length),
              ]),
            ),
          ),
          if (_chapters.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyView(
                icon: Icons.menu_book_outlined,
                message: 'Chưa có chương nào cho ngôn ngữ này.',
                hint:
                    'Nguồn có thể chưa đăng bản dịch. Thử đổi ngôn ngữ ở màn '
                    'Truyện mới, hoặc tải lại.',
                action: OutlinedButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Tải lại'),
                ),
              ),
            )
          else if (visible.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyView(
                icon: Icons.search_off_rounded,
                message: 'Không có chương nào khớp “$_filter”.',
                action: TextButton.icon(
                  onPressed: () {
                    _chapterFilter.clear();
                    setState(() => _filter = '');
                  },
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Xoá lọc'),
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(gutter, 0, gutter, AppSpace.loose),
              sliver: SliverList.builder(
                itemCount: visible.length,
                itemBuilder: (context, i) {
                  final (orig, chapter) = visible[i];
                  return DetailChapterTile(
                    label: chapter.label(orig),
                    chapter: chapter,
                    downloaded: DownloadManager.instance.isDownloaded(
                      m.id,
                      chapter.id,
                    ),
                    onTap: () => _openReader(chapter),
                    onDownload: () => _downloadChapter(chapter),
                    onRemove: () =>
                        DownloadManager.instance.remove(m.id, chapter.id),
                  );
                },
              ),
            ),
          // Dòng "Cùng tác giả" — chỉ khi biết authorId (nguồn REST) và nạp
          // được; ngược lại tự ẩn nên không để lại khoảng trống.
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
    );
  }

  /// Đầu mục chương: số lượng + đảo thứ tự + ô lọc (chỉ khi danh sách đủ dài
  /// để lọc có ý nghĩa).
  Widget _chapterTools(int visibleCount) {
    final theme = Theme.of(context);
    final showFilter = _chapters.length > 20;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _filter.isEmpty
                    ? 'Chương (${_chapters.length})'
                    : 'Chương ($visibleCount/${_chapters.length})',
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (_chapters.length > 1)
              PillChoice(
                label: _newestFirst ? 'Mới nhất' : 'Cũ nhất',
                icon: _newestFirst
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                selected: _newestFirst,
                onTap: () => setState(() => _newestFirst = !_newestFirst),
              ),
          ],
        ),
        if (showFilter) ...[
          const SizedBox(height: AppSpace.normal),
          SizedBox(
            height: AppControl.fieldHeight,
            child: TextField(
              controller: _chapterFilter,
              onChanged: (v) => setState(() => _filter = v),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Nhảy tới chương…',
                prefixIcon: const Icon(Icons.search, size: AppControl.iconSize),
                prefixIconConstraints: const BoxConstraints(minWidth: 36),
                suffixIcon: _filter.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Xoá lọc',
                        iconSize: AppControl.iconSize,
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _chapterFilter.clear();
                          setState(() => _filter = '');
                        },
                      ),
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpace.tight),
      ],
    );
  }

  void _openDetail(Manga related) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailPage(api: widget.api, mangaId: related.id),
      ),
    );
  }

  /// Chạm vào thể loại trong header — mở danh sách truyện cùng thể loại.
  void _openGenre(String genre) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GenrePage(api: widget.api, genre: genre),
      ),
    );
  }

  /// Theo dõi / bỏ theo dõi, kèm một câu xác nhận **và nút hoàn tác**.
  ///
  /// Trước đây bấm xong chỉ có trái tim đổi màu ở góc trên — bấm nhầm lúc đang
  /// cuộn giữa trang thì không thấy gì, mà tủ truyện thì đã đổi.
  Future<void> _toggleFollow(Manga m) async {
    final messenger = ScaffoldMessenger.of(context);
    final wasFollowed = LibraryStore.instance.isFollowed(m.id);
    await LibraryStore.instance.toggle(m);
    if (!mounted) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          wasFollowed ? 'Đã bỏ theo dõi truyện.' : 'Đã thêm vào tủ truyện.',
        ),
        action: SnackBarAction(
          label: 'Hoàn tác',
          onPressed: () => LibraryStore.instance.toggle(m),
        ),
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

/// Băng "làm mới hỏng nhưng vẫn còn dữ liệu cũ" — nhẹ hơn [ErrorView] vì trang
/// vẫn dùng được, chỉ là số liệu có thể cũ.
class _StaleBanner extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const _StaleBanner({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpace.normal + 4),
      decoration: BoxDecoration(
        color: p.warn.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppControl.radius),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 18, color: p.warn),
          const SizedBox(width: AppSpace.normal),
          Expanded(
            child: Text(
              'Tải lại không thành công — vẫn đang hiện dữ liệu cũ.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Thử lại')),
        ],
      ),
    );
  }
}

/// Nút theo dõi trên thanh tiêu đề trang chi tiết.
///
/// Màu lấy từ `colorScheme.error` chứ không phải `Colors.redAccent`: trái tim
/// phải là **cùng một sắc đỏ** với mọi thứ khác trong app ở cả hai theme — đỏ
/// cứng của Material trên nền sáng chói hơn hẳn phần còn lại.
class _FollowButton extends StatelessWidget {
  final Manga manga;
  final VoidCallback onToggle;
  const _FollowButton({required this.manga, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final followed = LibraryStore.instance.isFollowed(manga.id);
    return IconButton(
      tooltip: followed ? 'Bỏ theo dõi' : 'Theo dõi',
      icon: Icon(
        followed ? Icons.favorite : Icons.favorite_border,
        color: followed ? Theme.of(context).colorScheme.error : null,
      ),
      onPressed: onToggle,
    );
  }
}

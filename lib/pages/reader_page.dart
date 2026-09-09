import 'dart:async';

import 'package:flutter/material.dart';

import '../models/chapter.dart';
import '../models/manga.dart';
import '../services/download/auto_download.dart';
import '../services/download/download_manager.dart';
import '../services/manga_api.dart';
import '../services/reader/reader_display.dart';
import '../theme/app_theme.dart';
import '../widgets/skeleton.dart';
import '../widgets/status_views.dart';
import 'reader/reader_bars.dart';
import 'reader/reader_chapter_cache.dart';
import 'reader/reader_chapter_end.dart';
import 'reader/reader_chapter_sheet.dart';
import 'reader/reader_display_sheet.dart';
import 'reader/reader_paged_view.dart';
import 'reader/reader_progress_recorder.dart';
import 'reader/reader_strip.dart';

/// Trình đọc truyện tranh: **dải dọc liên tục, ảnh kín chiều ngang** — cuộn
/// một mạch hết chương như mọi trang đọc truyện, không lật ngang từng trang.
///
/// Chạm để ẩn/hiện thanh điều khiển, cuộn xuống thì thanh tự lui. Ưu tiên ảnh
/// đã tải về máy nếu có, và ghi tiến độ đọc vào lịch sử.
class ReaderPage extends StatefulWidget {
  final MangaApi api;
  final Manga manga;
  final List<Chapter> chapters;
  final int initialIndex;
  final int initialPage;

  const ReaderPage({
    super.key,
    required this.api,
    required this.manga,
    required this.chapters,
    required this.initialIndex,
    this.initialPage = 0,
  });

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late final ReaderProgressRecorder _progress = ReaderProgressRecorder(
    manga: widget.manga,
    sourceId: widget.api.source.id,
    totalChapters: widget.chapters.length,
  );

  /// Cache ảnh chương ngay trong phiên đọc: chuyển Next/Prev là render ảnh
  /// đã tải, khỏi chờ mạng kéo lại → không thấy skeleton lúc qua chương.
  final ReaderChapterCache _chapterCache = ReaderChapterCache();

  late int _chapterIndex;
  List<String> _pages = [];
  bool _offline = false;
  bool _loading = true;
  String? _error;
  bool _controlsVisible = true;

  /// Trang mở đầu của chương đang xem: lần đầu lấy từ lịch sử, đổi chương thì
  /// về 0 — giữ lại sẽ nhảy thẳng vào giữa chương mới.
  late int _startPage;
  int _pageIndex = 0;

  /// App chuyển nền (về Home, đổi app…) mà `ReaderPage` chưa bị dispose —
  /// `ReaderProgressRecorder` gom theo nhịp 600ms, nên trang cuối cùng còn
  /// treo trong timer sẽ chưa được ghi. Flush ngay để không mất chỗ đọc.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onInactive: _flushProgress,
    onDetach: _flushProgress,
  );

  @override
  void initState() {
    super.initState();
    // `chapters` rỗng thì clamp(0, -1) ném ArgumentError ngay trong initState
    // -> màn đỏ trước cả khi kịp báo "chưa có chương". Chặn ở đây.
    _chapterIndex = widget.chapters.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.chapters.length - 1);
    _startPage = widget.initialPage;
    _pageIndex = _startPage;
    if (widget.chapters.isNotEmpty) {
      _loadPages();
      // Mở truyện là chủ động tự tải những chương kế chưa có (nếu đã bật + có
      // WiFi) để đọc offline được khi du lịch.
      AutoDownloadService.instance.onRead(widget.manga, widget.chapters);
    }
    _lifecycle;
  }

  void _flushProgress() => _progress.flush();

  @override
  void dispose() {
    AutoDownloadService.instance.clearActive(widget.manga.id);
    _lifecycle.dispose();
    _progress.dispose();
    super.dispose();
  }

  Chapter? get _chapter =>
      widget.chapters.isEmpty ? null : widget.chapters[_chapterIndex];

  String get _chapterLabel => _chapter?.label(_chapterIndex) ?? '';

  Future<void> _loadPages() async {
    final chapter = _chapter;
    if (chapter == null) return;
    setState(() {
      _loading = true;
      _error = null;
      _pageIndex = _startPage;
    });
    // Ưu tiên cache phiên đọc (đã vào chương này trước trong cùng lần mở
    // trình đọc) — render ảnh ngay, khỏi chờ mạng, không cần qua trạng thái
    // loading. Giữ side effect (record tiến độ) ngoài setState.
    final cached = _chapterCache.get(chapter.id);
    if (cached != null) {
      setState(() {
        _pages = cached.pages;
        _offline = cached.offline;
        _loading = false;
      });
      _progress
        ..useChapter(chapter, _chapterIndex)
        ..usePageCount(cached.pages.length)
        ..record(_pageIndex);
      _prefetchNext();
      return;
    }

    try {
      final dm = DownloadManager.instance;
      var pages = dm.isDownloaded(widget.manga.id, chapter.id)
          ? await dm.localPages(widget.manga.id, chapter.id)
          : const <String>[];
      // Manifest bảo "đã tải" nhưng file không còn (đổi thư mục lưu, hoặc
      // xoá ngoài app) -> quay về tải mạng, đừng bắt người đọc nhìn "chưa có
      // ảnh". Nếu chương muốn mở là chương kế (cuộn Đọc tiếp) thì cache
      // offline không có — tải mạng ngay.
      final offline = pages.isNotEmpty;
      if (pages.isEmpty) {
        pages = await widget.api.fetchChapterPages(chapter.id);
      }
      if (!mounted) return;
      setState(() {
        _pages = pages;
        _offline = offline;
        _loading = false;
      });
      _progress
        ..useChapter(chapter, _chapterIndex)
        ..usePageCount(pages.length)
        ..record(_pageIndex);
      // Lưu chương vừa tải vào cache phiên đọc — quay lại chương này sau đó
      // trong cùng lần mở trình đọc là render ảnh ngay, không gọi mạng nữa.
      _chapterCache.put(chapter.id, pages, offline: offline);
      _prefetchNext();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  /// Bơm ảnh chương kế vào cache phiên đọc ngay khi đang xem chương này —
  /// cuộn tới "Chương sau" không thấy skeleton. Chỉ gợi ý, lỗi mạng thì bỏ
  /// qua (Lỗi hay xoá luôn chương đang mở của user — phần thân dưới tự retry
  /// lại khi thật sự cần).
  Future<void> _prefetchNext() async {
    final nextIndex = _chapterIndex + 1;
    if (nextIndex >= widget.chapters.length) return;
    final next = widget.chapters[nextIndex];
    if (_chapterCache.contains(next.id)) return;
    if (DownloadManager.instance.isDownloaded(widget.manga.id, next.id)) {
      // Đã tải offline thì đọc từ đĩa, không tốn mạng.
      final local = await DownloadManager.instance.localPages(
        widget.manga.id,
        next.id,
      );
      if (local.isNotEmpty) {
        _chapterCache.put(next.id, local, offline: true);
      }
      return;
    }
    try {
      final pages = await widget.api.fetchChapterPages(next.id);
      _chapterCache.put(next.id, pages, offline: false);
    } catch (_) {
      // Prefetch là tối ưu — lỗi thì thôi, chương kế tải lại khi cần.
    }
  }

  void _onPageChanged(int index) {
    setState(() => _pageIndex = index);
    _progress.record(index);
  }

  void _goToChapter(int index) {
    if (index < 0 ||
        index >= widget.chapters.length ||
        index == _chapterIndex) {
      return;
    }
    setState(() {
      _chapterIndex = index;
      _startPage = 0;
      _controlsVisible = true;
    });
    _loadPages();
  }

  Future<void> _openChapterSheet() async {
    final picked = await showReaderChapterSheet(
      context: context,
      mangaId: widget.manga.id,
      chapters: widget.chapters,
      currentIndex: _chapterIndex,
    );
    if (picked != null) _goToChapter(picked);
  }

  void _hideControls() {
    if (!_controlsVisible) return;
    setState(() => _controlsVisible = false);
  }

  Future<void> _openDisplaySheet() => showReaderDisplay(context);

  @override
  Widget build(BuildContext context) {
    final hasNext = _chapterIndex < widget.chapters.length - 1;
    // Nền canvas theo tuỳ chọn hiển thị (sống) — notifier giúp trình đọc tự
    // vẽ lại khi người dùng đổi màu nền trong sheet.
    return ValueListenableBuilder<ReaderDisplay>(
      valueListenable: ReaderDisplayStore.instance.display,
      builder: (context, display, _) => Scaffold(
        backgroundColor: display.background,
        body: Stack(
          children: [
            Positioned.fill(child: _body(hasNext)),
            // Thanh điều khiển trước đây biến mất/hiện ra tức thì giữa lúc đang
            // cuộn — giật mắt và dễ tưởng app vừa nhảy trang. Mờ dần trong một
            // nhịp ngắn; lúc đã ẩn thì `IgnorePointer` trả toàn bộ vùng chạm về
            // cho dải ảnh.
            IgnorePointer(
              ignoring: !_controlsVisible,
              child: AnimatedOpacity(
                opacity: _controlsVisible ? 1 : 0,
                duration: AppMotion.swap,
                child: ReaderChrome(
                  mangaTitle: widget.manga.title,
                  chapterLabel: _chapterLabel,
                  page: _pageIndex,
                  pageCount: _pages.length,
                  offline: _offline,
                  chapterIndex: _chapterIndex,
                  chapterCount: widget.chapters.length,
                  onPrev: _chapterIndex > 0
                      ? () => _goToChapter(_chapterIndex - 1)
                      : null,
                  onNext: hasNext
                      ? () => _goToChapter(_chapterIndex + 1)
                      : null,
                  onOpenList: _openChapterSheet,
                  onOpenDisplay: _openDisplaySheet,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Bọc các trạng thái không-phải-ảnh trong theme tối.
  ///
  /// Trình đọc luôn nền đen, còn `EmptyView`/`ErrorView` lấy màu chữ từ theme
  /// của app: ai để giao diện Sáng thì chữ #1B1B1B nằm trên nền đen — coi như
  /// mất chữ, mất luôn cả nút "Thử lại".
  Widget _onBlack(Widget child) => Theme(data: AppTheme.dark(), child: child);

  Widget _body(bool hasNext) {
    if (widget.chapters.isEmpty) {
      return _onBlack(
        const EmptyView(
          icon: Icons.menu_book_outlined,
          message: 'Truyện này chưa có chương nào.',
        ),
      );
    }
    // Khung ảnh thay cho vòng quay: dải đọc là các trang cao kín bề ngang, cho
    // thấy đúng dáng đó thì mắt đã đặt sẵn vào chỗ ảnh sắp hiện.
    if (_loading) return _onBlack(const _ReaderSkeleton());
    if (_error != null) {
      return _onBlack(ErrorView(message: _error!, onRetry: _loadPages));
    }
    if (_pages.isEmpty) {
      return _onBlack(
        const EmptyView(
          icon: Icons.image_not_supported_outlined,
          message: 'Chương này chưa có ảnh.',
        ),
      );
    }
    // gap/fit/mode lấy trực tiếp từ store tuỳ chọn hiển thị (dải được build lại
    // qua ValueListenableBuilder ở trên). Đổi chương = view mới hoàn toàn: khoá
    // theo id chương để state cuộn/lật dựng lại sạch.
    final display = ReaderDisplayStore.instance.display.value;
    final key = ValueKey(_chapter!.id);
    final footer = ReaderChapterEnd(
      chapterLabel: _chapterLabel,
      onNext: hasNext ? () => _goToChapter(_chapterIndex + 1) : null,
    );
    final onPrevChapter = _chapterIndex > 0
        ? () => _goToChapter(_chapterIndex - 1)
        : null;
    final onNextChapter = hasNext
        ? () => _goToChapter(_chapterIndex + 1)
        : null;

    if (display.mode == ReaderMode.paged) {
      return ReaderPagedView(
        key: key,
        pages: _pages,
        offline: _offline,
        initialPage: _startPage,
        fit: display.fit,
        onPageChanged: _onPageChanged,
        onTap: () => setState(() => _controlsVisible = !_controlsVisible),
        onPrevChapter: onPrevChapter,
        onNextChapter: onNextChapter,
        footer: footer,
      );
    }
    return ReaderStrip(
      key: key,
      pages: _pages,
      offline: _offline,
      initialPage: _startPage,
      gap: display.gap,
      fit: display.fit,
      onPageChanged: _onPageChanged,
      onTap: () => setState(() => _controlsVisible = !_controlsVisible),
      onScrollForward: _hideControls,
      onPrevChapter: onPrevChapter,
      onNextChapter: onNextChapter,
      footer: footer,
    );
  }
}

/// Khung chương đang tải: vài trang cao kín bề ngang, đúng dáng dải đọc.
class _ReaderSkeleton extends StatelessWidget {
  const _ReaderSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      // Không cho cuộn: đây chỉ là chỗ giữ chỗ, cuộn được sẽ làm người đọc
      // tưởng ảnh đã về mà mình đang trượt qua.
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: const [
        SkeletonBox(height: 320, borderRadius: BorderRadius.zero),
        SizedBox(height: 2),
        SkeletonBox(height: 320, borderRadius: BorderRadius.zero),
        SizedBox(height: 2),
        SkeletonBox(height: 320, borderRadius: BorderRadius.zero),
      ],
    );
  }
}

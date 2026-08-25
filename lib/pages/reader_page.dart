import 'package:flutter/material.dart';

import '../models/chapter.dart';
import '../models/manga.dart';
import '../services/download/download_manager.dart';
import '../services/manga_api.dart';
import '../widgets/status_views.dart';
import 'reader/reader_bars.dart';
import 'reader/reader_chapter_end.dart';
import 'reader/reader_chapter_sheet.dart';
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
  );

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
    if (widget.chapters.isNotEmpty) _loadPages();
  }

  @override
  void dispose() {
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
    try {
      final dm = DownloadManager.instance;
      var pages = dm.isDownloaded(widget.manga.id, chapter.id)
          ? await dm.localPages(widget.manga.id, chapter.id)
          : const <String>[];
      // Manifest bảo "đã tải" nhưng file không còn (đổi thư mục lưu, hoặc xoá
      // ngoài app) -> quay về tải mạng, đừng bắt người đọc nhìn "chưa có ảnh".
      final offline = pages.isNotEmpty;
      if (pages.isEmpty) pages = await widget.api.fetchChapterPages(chapter.id);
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
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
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

  @override
  Widget build(BuildContext context) {
    final hasNext = _chapterIndex < widget.chapters.length - 1;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(child: _body(hasNext)),
          if (_controlsVisible)
            ReaderChrome(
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
              onNext: hasNext ? () => _goToChapter(_chapterIndex + 1) : null,
              onOpenList: _openChapterSheet,
            ),
        ],
      ),
    );
  }

  Widget _body(bool hasNext) {
    if (widget.chapters.isEmpty) {
      return const EmptyView(
        icon: Icons.menu_book_outlined,
        message: 'Truyện này chưa có chương nào.',
      );
    }
    if (_loading) return const LoadingView();
    if (_error != null) return ErrorView(message: _error!, onRetry: _loadPages);
    if (_pages.isEmpty) {
      return const EmptyView(
        icon: Icons.image_not_supported_outlined,
        message: 'Chương này chưa có ảnh.',
      );
    }
    return ReaderStrip(
      // Đổi chương = dải mới hoàn toàn: khoá theo id chương để state cuộn dựng
      // lại sạch, thay vì gỡ rối vị trí cũ trong `didUpdateWidget`.
      key: ValueKey(_chapter!.id),
      pages: _pages,
      offline: _offline,
      initialPage: _startPage,
      onPageChanged: _onPageChanged,
      onTap: () => setState(() => _controlsVisible = !_controlsVisible),
      onScrollForward: _hideControls,
      footer: ReaderChapterEnd(
        chapterLabel: _chapterLabel,
        onNext: hasNext ? () => _goToChapter(_chapterIndex + 1) : null,
      ),
    );
  }
}

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';

import '../services/source/image_headers.dart';
import 'package:flutter/material.dart';

import '../models/chapter.dart';
import '../models/manga.dart';
import '../services/download/download_manager.dart';
import '../services/manga_api.dart';
import '../services/storage/history_store.dart';
import '../widgets/status_views.dart';

/// Reader đọc ảnh manga từng trang: PageView ngang, bấm giữa mở/ẩn control,
/// phóng to, chuyển chương qua bottom sheet. Ưu tiên ảnh local (offline) nếu
/// chương đã tải, tự ghi tiến độ vào lịch sử.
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
  late int _chapterIndex;
  List<String> _pages = [];
  bool _offline = false;
  bool _loading = true;
  String? _error;
  bool _controlsVisible = true;
  int _pageIndex = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    // `chapters` rỗng thì clamp(0, -1) ném ArgumentError ngay trong initState
    // -> màn đỏ trước cả khi kịp báo "chưa có chương". Chặn ở đây.
    _chapterIndex = widget.chapters.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.chapters.length - 1);
    _pageIndex = widget.initialPage;
    _pageController = PageController(initialPage: _pageIndex);
    if (widget.chapters.isNotEmpty) _loadPages(startPage: _pageIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// Nạp ảnh của chương đang chọn. [startPage] là trang muốn mở — chỉ lần
  /// đầu mới lấy từ lịch sử; đổi chương thì phải về 0, giữ `initialPage` sẽ
  /// nhảy vào giữa chương mới.
  Future<void> _loadPages({int startPage = 0}) async {
    setState(() {
      _loading = true;
      _error = null;
      _pageIndex = startPage;
    });
    try {
      final chapter = widget.chapters[_chapterIndex];
      final dm = DownloadManager.instance;
      List<String> pages;
      var offline = false;
      if (dm.isDownloaded(widget.manga.id, chapter.id)) {
        pages = await dm.localPages(widget.manga.id, chapter.id);
        offline = true;
      } else {
        pages = await widget.api.fetchChapterPages(chapter.id);
      }
      if (!mounted) return;
      setState(() {
        _pages = pages;
        _offline = offline;
        _loading = false;
      });
      // Đổi chương: PageView vừa được dựng lại với itemCount mới, controller
      // chưa attach ngay — jump sau frame để chắc chắn nó ở đúng trang khởi đầu.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // `mounted` KHÔNG đủ: chương ra 0 trang (CDN đổi layout, ảnh bị chặn)
        // thì `_buildMain` trả EmptyView — không có PageView nào để controller
        // bám vào, và `jumpToPage` assert "not attached" làm đỏ màn thay vì
        // hiện "Chương này chưa có ảnh".
        if (!mounted || !_pageController.hasClients) return;
        _pageController.jumpToPage(_pageIndex);
      });
      _record(currentPage: _pageIndex);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  void _record({required int currentPage}) {
    if (_chapterIndex < 0 || _chapterIndex >= widget.chapters.length) return;
    if (_pages.isEmpty) return;
    HistoryStore.instance.record(
      widget.manga,
      widget.chapters[_chapterIndex],
      _chapterIndex,
      currentPage.clamp(0, _pages.length - 1),
    );
  }

  void _goToChapter(int index) {
    if (index < 0 ||
        index >= widget.chapters.length ||
        index == _chapterIndex) {
      return;
    }
    setState(() => _chapterIndex = index);
    _loadPages();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(child: _buildMain()),
          if (_controlsVisible) ...[
            Positioned(top: 0, left: 0, right: 0, child: _buildTopBar()),
            Positioned(bottom: 0, left: 0, right: 0, child: _buildBottomBar()),
          ],
        ],
      ),
    );
  }

  Widget _buildMain() {
    if (widget.chapters.isEmpty) {
      return const EmptyView(
        icon: Icons.menu_book_outlined,
        message: 'Truyện này chưa có chương nào.',
      );
    }
    if (_loading) return const LoadingView();
    if (_error != null) {
      return ErrorView(message: _error!, onRetry: _loadPages);
    }
    if (_pages.isEmpty) {
      return const EmptyView(
        icon: Icons.image_not_supported_outlined,
        message: 'Chương này chưa có ảnh.',
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _controlsVisible = !_controlsVisible),
      // Màn chạm toàn trang là nút ngầm hiểu bật/tắt điều khiển — khai
      // button + label để screen reader đọc được (không có là vô thanh).
      child: Semantics(
        button: true,
        label: _controlsVisible ? 'Ẩn điều khiển' : 'Hiện điều khiển',
        child: PageView.builder(
          controller: _pageController,
          itemCount: _pages.length,
          onPageChanged: (i) {
            setState(() => _pageIndex = i);
            _record(currentPage: i);
          },
          itemBuilder: (context, i) => InteractiveViewer(
            maxScale: 4,
            child: Center(child: _pageImage(_pages[i])),
          ),
        ),
      ),
    );
  }

  Widget _pageImage(String path) {
    final loading = const SizedBox(
      width: 40,
      height: 40,
      child: CircularProgressIndicator(color: Colors.white),
    );
    final error = const Icon(
      Icons.broken_image_outlined,
      color: Colors.white38,
      size: 60,
    );
    if (_offline) {
      return Image.file(
        File(path),
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => error,
      );
    }
    final ref = ImageHeaders.instance.referer.value;
    return CachedNetworkImage(
      imageUrl: path,
      fit: BoxFit.contain,
      httpHeaders: ref == null ? null : {'Referer': ref},
      placeholder: (_, _) => loading,
      errorWidget: (_, _, _) => error,
    );
  }

  Widget _buildTopBar() {
    return Container(
      color: Colors.black.withValues(alpha: 0.85),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Quay lại',
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.manga.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        _pages.isEmpty
                            ? _chapterLabel()
                            : '${_chapterLabel()} · Trang '
                                  '${_pageIndex + 1}/${_pages.length}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      if (_offline) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.offline_pin,
                          color: Colors.lightGreenAccent,
                          size: 14,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _chapterLabel() {
    if (widget.chapters.isEmpty) return '';
    final c = widget.chapters[_chapterIndex];
    return 'Chương ${c.display.isNotEmpty ? c.display : _chapterIndex + 1}';
  }

  Widget _buildBottomBar() {
    final hasPrev = _chapterIndex > 0;
    final hasNext = _chapterIndex < widget.chapters.length - 1;
    return Container(
      color: Colors.black.withValues(alpha: 0.85),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              tooltip: 'Chương trước',
              icon: const Icon(Icons.skip_previous, color: Colors.white),
              onPressed: hasPrev ? () => _goToChapter(_chapterIndex - 1) : null,
            ),
            // Row spaceEvenly cấp unconstrained width → button bị ép infinity,
            // ném "BoxConstraints forces an infinite width", treo app. Bọc
            // Flexible để button co theo nội dung.
            Flexible(
              child: OutlinedButton.icon(
                onPressed: () => _showChapterSheet(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                ),
                icon: const Icon(Icons.list, size: 18),
                label: Text(
                  'Chương ${_chapterIndex + 1}/${widget.chapters.length}',
                ),
              ),
            ),
            IconButton(
              tooltip: 'Chương sau',
              icon: const Icon(Icons.skip_next, color: Colors.white),
              onPressed: hasNext ? () => _goToChapter(_chapterIndex + 1) : null,
            ),
          ],
        ),
      ),
    );
  }

  void _showChapterSheet() {
    final dm = DownloadManager.instance;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        builder: (context, scrollController) => ListView.builder(
          controller: scrollController,
          itemCount: widget.chapters.length,
          itemBuilder: (context, i) {
            final selected = i == _chapterIndex;
            final downloaded = dm.isDownloaded(
              widget.manga.id,
              widget.chapters[i].id,
            );
            return ListTile(
              leading: Icon(
                downloaded ? Icons.check_circle : Icons.menu_book_outlined,
                color: downloaded ? Colors.green : null,
              ),
              title: Text(
                widget.chapters[i].display,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: selected
                  ? const Icon(Icons.check, color: Colors.blue)
                  : null,
              selected: selected,
              onTap: () {
                Navigator.of(sheetContext).pop();
                _goToChapter(i);
              },
            );
          },
        ),
      ),
    );
  }
}

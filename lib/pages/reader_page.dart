import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/chapter.dart';
import '../services/manga_api.dart';
import '../theme/tokens.dart';
import '../widgets/status_views.dart';

/// Reader đọc ảnh manga từng trang: PageView ngang, bấm giữa mở/ẩn control,
/// vuốt chuyển trang, phóng to, chuyển chương qua bottom sheet.
class ReaderPage extends StatefulWidget {
  final MangaApi api;
  final String mangaId;
  final String mangaTitle;
  final List<Chapter> chapters;
  final int initialIndex;

  const ReaderPage({
    super.key,
    required this.api,
    required this.mangaId,
    required this.mangaTitle,
    required this.chapters,
    required this.initialIndex,
  });

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late int _chapterIndex;
  List<String> _pages = [];
  bool _loading = true;
  String? _error;
  bool _controlsVisible = true;
  int _pageIndex = 0;

  @override
  void initState() {
    super.initState();
    _chapterIndex = widget.initialIndex.clamp(0, widget.chapters.length - 1);
    _loadPages();
  }

  Future<void> _loadPages() async {
    setState(() {
      _loading = true;
      _error = null;
      _pageIndex = 0;
    });
    try {
      final chapter = widget.chapters[_chapterIndex];
      final pages = await widget.api.fetchChapterPages(chapter.id);
      if (!mounted) return;
      setState(() {
        _pages = pages;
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

  void _goToChapter(int index) {
    if (index < 0 || index >= widget.chapters.length || index == _chapterIndex) {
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
      child: PageView.builder(
        itemCount: _pages.length,
        onPageChanged: (i) => setState(() => _pageIndex = i),
        itemBuilder: (context, i) => InteractiveViewer(
          maxScale: 4,
          child: Center(
            child: CachedNetworkImage(
              imageUrl: _pages[i],
              fit: BoxFit.contain,
              placeholder: (_, __) => const SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(color: Colors.white),
              ),
              errorWidget: (_, __, ___) => const Icon(
                Icons.broken_image_outlined,
                color: Colors.white38,
                size: 60,
              ),
            ),
          ),
        ),
      ),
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
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.mangaTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${_chapterLabel()} · Trang ${_pageIndex + 1}/${_pages.length}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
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
              icon: const Icon(Icons.skip_previous, color: Colors.white),
              onPressed: hasPrev ? () => _goToChapter(_chapterIndex - 1) : null,
            ),
            OutlinedButton.icon(
              onPressed: () => _showChapterSheet(),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white38),
              ),
              icon: const Icon(Icons.list, size: 18),
              label: Text('Chương ${_chapterIndex + 1}/${widget.chapters.length}'),
            ),
            IconButton(
              icon: const Icon(Icons.skip_next, color: Colors.white),
              onPressed: hasNext ? () => _goToChapter(_chapterIndex + 1) : null,
            ),
          ],
        ),
      ),
    );
  }

  void _showChapterSheet() {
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
            return ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(widget.chapters[i].display,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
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

import 'package:flutter/material.dart';

import '../../models/chapter.dart';
import '../../services/download/download_manager.dart';
import '../../theme/tokens.dart';

/// Bảng chọn chương. Trả về index chương được chọn, `null` nếu đóng suông.
Future<int?> showReaderChapterSheet({
  required BuildContext context,
  required String mangaId,
  required List<Chapter> chapters,
  required int currentIndex,
}) {
  return showModalBottomSheet<int>(
    context: context,
    backgroundColor: Theme.of(context).colorScheme.surface,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      builder: (context, scrollController) => _ChapterList(
        controller: scrollController,
        mangaId: mangaId,
        chapters: chapters,
        currentIndex: currentIndex,
        onPick: (i) => Navigator.of(sheetContext).pop(i),
      ),
    ),
  );
}

class _ChapterList extends StatelessWidget {
  final ScrollController controller;
  final String mangaId;
  final List<Chapter> chapters;
  final int currentIndex;
  final ValueChanged<int> onPick;

  const _ChapterList({
    required this.controller,
    required this.mangaId,
    required this.chapters,
    required this.currentIndex,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final dm = DownloadManager.instance;
    final p = context.palette;
    return ListView.builder(
      controller: controller,
      itemCount: chapters.length,
      itemBuilder: (context, i) {
        final selected = i == currentIndex;
        final downloaded = dm.isDownloaded(mangaId, chapters[i].id);
        return ListTile(
          leading: Icon(
            downloaded ? Icons.check_circle : Icons.menu_book_outlined,
            color: downloaded ? p.online : null,
          ),
          title: Text(
            chapters[i].label(i),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: selected
              ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
              : null,
          selected: selected,
          onTap: () => onPick(i),
        );
      },
    );
  }
}

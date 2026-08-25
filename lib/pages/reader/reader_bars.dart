import 'package:flutter/material.dart';

/// Nền thanh điều khiển nổi trên ảnh — mờ đủ đậm để chữ trắng đọc được trên
/// mọi trang truyện (trang trắng lẫn trang đen).
const _chromeFill = Color(0xD9000000);

/// Thanh trên: quay lại + tên truyện + chương/trang đang đọc.
class ReaderTopBar extends StatelessWidget {
  final String mangaTitle;
  final String chapterLabel;
  final int page;
  final int pageCount;
  final bool offline;

  const ReaderTopBar({
    super.key,
    required this.mangaTitle,
    required this.chapterLabel,
    required this.page,
    required this.pageCount,
    required this.offline,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _chromeFill,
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
                    mangaTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          // Chưa có trang nào thì "Trang 1/0" là số rác.
                          pageCount == 0
                              ? chapterLabel
                              : '$chapterLabel · Trang ${page + 1}/$pageCount',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (offline) ...[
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
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

/// Thanh dưới: chương trước / danh sách chương / chương sau.
class ReaderBottomBar extends StatelessWidget {
  final int chapterIndex;
  final int chapterCount;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final VoidCallback onOpenList;

  const ReaderBottomBar({
    super.key,
    required this.chapterIndex,
    required this.chapterCount,
    required this.onPrev,
    required this.onNext,
    required this.onOpenList,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _chromeFill,
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              tooltip: 'Chương trước',
              icon: const Icon(Icons.skip_previous, color: Colors.white),
              onPressed: onPrev,
            ),
            // Row `spaceEvenly` cấp width vô hạn cho con -> nút full-width ném
            // "BoxConstraints forces an infinite width". Flexible cho nó co lại.
            Flexible(
              child: OutlinedButton.icon(
                onPressed: onOpenList,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                ),
                icon: const Icon(Icons.list, size: 18),
                label: Text('Chương ${chapterIndex + 1}/$chapterCount'),
              ),
            ),
            IconButton(
              tooltip: 'Chương sau',
              icon: const Icon(Icons.skip_next, color: Colors.white),
              onPressed: onNext,
            ),
          ],
        ),
      ),
    );
  }
}

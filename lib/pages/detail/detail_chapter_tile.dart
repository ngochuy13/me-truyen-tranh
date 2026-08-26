import 'package:flutter/material.dart';

import '../../models/chapter.dart';
import '../../theme/tokens.dart';

/// Một hàng chương: trạng thái tải, tên chương, số trang và nút hành động.
class DetailChapterTile extends StatelessWidget {
  final Chapter chapter;
  final String label;
  final bool downloaded;
  final VoidCallback onTap;
  final VoidCallback onDownload;
  final VoidCallback onRemove;
  const DetailChapterTile({
    super.key,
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
            Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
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

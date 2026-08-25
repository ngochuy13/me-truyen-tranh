import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../theme/tokens.dart';
import 'manga_cover.dart';

/// Ô lưới "bìa trên — tên dưới" dùng chung cho Danh mục & Tủ truyện (trước đây
/// hai màn tự chép lại cùng một widget).
class MangaCoverCell extends StatelessWidget {
  final Manga manga;
  final VoidCallback onTap;

  const MangaCoverCell({
    super.key,
    required this.manga,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppControl.cardRadius),
      hoverColor: context.surface.hoverFill,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: MangaCover(
              url: manga.coverUrl,
              width: double.infinity,
              height: double.infinity,
              radius: AppControl.cardRadius,
            ),
          ),
          const SizedBox(height: AppSpace.tight),
          Text(
            manga.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: p.textPrimary),
          ),
        ],
      ),
    );
  }
}

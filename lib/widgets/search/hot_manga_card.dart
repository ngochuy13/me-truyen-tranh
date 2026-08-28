import 'package:flutter/material.dart';

import '../../models/manga.dart';
import '../../theme/tokens.dart';
import '../glass_card.dart';
import '../manga_cover.dart';

/// Card "Đọc nhiều" trong màn Tìm kiếm — bìa dọc ~118×157 + title 2 dòng, dùng
/// cho tab-ngang các bộ hot của nguồn hỗ trợ sắp xếp.
class HotMangaCard extends StatelessWidget {
  final Manga manga;
  final VoidCallback onTap;

  const HotMangaCard({super.key, required this.manga, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      onTap: onTap,
      isInset: false,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            height: 157,
            child: MangaCover(
              url: manga.coverUrl,
              width: 118,
              height: 157,
              radius: 0,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.tight,
              AppSpace.tight,
              AppSpace.tight,
              AppSpace.tight,
            ),
            child: SizedBox(
              width: 118 - AppSpace.tight * 2,
              child: Text(
                manga.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../services/storage/library_store.dart';
import '../theme/tokens.dart';
import '../widgets/glass_card.dart';
import '../widgets/status_views.dart';

/// Một nhóm truyện trùng tên (sau khi chuẩn hoá) trong tủ.
typedef DuplicateGroup = ({String title, int count});

/// Gom truyện trùng tên trong tủ. Tách hàm thuần khỏi widget để test được.
List<DuplicateGroup> findDuplicates(List<Manga> items) {
  String norm(String t) =>
      t.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  final counts = <String, int>{};
  final labels = <String, String>{};
  for (final m in items) {
    final key = norm(m.title);
    counts[key] = (counts[key] ?? 0) + 1;
    labels.putIfAbsent(key, () => m.title);
  }
  return [
    for (final e in counts.entries)
      if (e.value > 1) (title: labels[e.key] ?? e.key, count: e.value),
  ];
}

/// Màn Ảnh trùng — rà tìm các mục trùng nhau trong tủ truyện (theo tên đã
/// chuẩn hoá: bỏ hoa/thường + khoảng trắng thừa).
class DuplicatesPage extends StatelessWidget {
  const DuplicatesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;

    return SafeArea(
      // Đọc `items` PHẢI nằm trong builder: tính ngoài thì tủ đổi mà màn này
      // vẫn hiện danh sách cũ (builder chạy lại nhưng đọc biến đã chốt).
      child: ListenableBuilder(
        listenable: LibraryStore.instance,
        builder: (context, _) {
          final items = LibraryStore.instance.items;
          final groups = findDuplicates(items);
          return ListView(
            padding: const EdgeInsets.all(AppSpace.page),
            children: [
              Text('Ảnh trùng', style: theme.textTheme.headlineSmall),
              Text(
                'Kiểm tra các bản trùng nhau trong tủ truyện.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpace.loose),
              if (items.isEmpty)
                const EmptyView(
                  icon: Icons.content_copy_outlined,
                  message: 'Tủ truyện trống.',
                  hint: 'Theo dõi vài truyện để kiểm tra trùng.',
                )
              else if (groups.isEmpty)
                const EmptyView(
                  icon: Icons.verified_outlined,
                  message: 'Không phát hiện mục trùng.',
                )
              else
                for (final g in groups)
                  _DuplicateTile(title: g.title, count: g.count),
            ],
          );
        },
      ),
    );
  }
}

class _DuplicateTile extends StatelessWidget {
  final String title;
  final int count;
  const _DuplicateTile({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.normal),
      child: GlassCard(
        padding: const EdgeInsets.all(AppSpace.normal),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: p.warn, size: 20),
            const SizedBox(width: AppSpace.normal),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.titleSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text('$count bản', style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

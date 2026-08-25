import 'package:flutter/material.dart';

import '../services/storage/library_store.dart';
import '../theme/tokens.dart';
import '../widgets/status_views.dart';

/// Màn Ảnh trùng — rà tìm các mục trùng nhau trong tủ truyện (theo tên đã
/// chuẩn hoá: bỏ hoa/thường + khoảng trắng thừa).
class DuplicatesPage extends StatefulWidget {
  const DuplicatesPage({super.key});

  @override
  State<DuplicatesPage> createState() => _DuplicatesPageState();
}

class _DuplicatesPageState extends State<DuplicatesPage> {
  String _norm(String title) =>
      title.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final items = LibraryStore.instance.items;

    final groups = <String, List<String>>{};
    final original = <String, String>{};
    for (final m in items) {
      final key = _norm(m.title);
      groups.putIfAbsent(key, () => []).add(m.id);
      original.putIfAbsent(key, () => m.title);
    }
    final dupGroups = groups.entries.where((e) => e.value.length > 1).toList();

    return SafeArea(
      child: ListenableBuilder(
        listenable: LibraryStore.instance,
        builder: (context, _) => ListView(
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
            else if (dupGroups.isEmpty)
              const EmptyView(
                icon: Icons.verified_outlined,
                message: 'Không phát hiện mục trùng.',
              )
            else
              ...dupGroups.map(
                (g) => _DuplicateTile(
                  title: original[g.key] ?? g.key,
                  count: g.value.length,
                ),
              ),
          ],
        ),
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
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.normal),
      padding: const EdgeInsets.all(AppSpace.normal),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(AppControl.radius),
        border: Border.all(color: p.warn.withValues(alpha: 0.4)),
      ),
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
    );
  }
}

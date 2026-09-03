import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../services/storage/library_store.dart';
import '../theme/tokens.dart';
import '../utils/responsive.dart';
import '../widgets/glass_card.dart';
import '../widgets/section_header.dart';
import '../widgets/status_views.dart';

/// Một nhóm truyện trùng tên (sau khi chuẩn hoá) trong tủ.
///
/// [items] giữ đúng các bản trong nhóm để màn hình còn **xử lý** được chúng —
/// báo "có 3 bản trùng" mà không cho bỏ bớt thì người dùng biết rồi phải làm gì?
typedef DuplicateGroup = ({String title, int count, List<Manga> items});

/// Gom truyện trùng tên trong tủ. Tách hàm thuần khỏi widget để test được.
List<DuplicateGroup> findDuplicates(List<Manga> items) {
  String norm(String t) =>
      t.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  final groups = <String, List<Manga>>{};
  final labels = <String, String>{};
  for (final m in items) {
    final key = norm(m.title);
    groups.putIfAbsent(key, () => <Manga>[]).add(m);
    labels.putIfAbsent(key, () => m.title);
  }
  return [
    for (final e in groups.entries)
      if (e.value.length > 1)
        (title: labels[e.key] ?? e.key, count: e.value.length, items: e.value),
  ];
}

/// Màn Ảnh trùng — rà tìm các mục trùng nhau trong tủ truyện (theo tên đã
/// chuẩn hoá: bỏ hoa/thường + khoảng trắng thừa).
class DuplicatesPage extends StatelessWidget {
  /// Đường thoát khi tủ trống: sang tab duyệt truyện.
  final VoidCallback? onExplore;

  /// Mở tủ truyện — nút đi kèm khi màn này không còn việc gì để làm.
  final VoidCallback? onOpenLibrary;

  const DuplicatesPage({super.key, this.onExplore, this.onOpenLibrary});

  /// Lề ngang: desktop thoáng, điện thoại sát mép hơn.
  double _gutter(BuildContext context) =>
      Breakpoints.isWide(context) ? AppSpace.page : AppSpace.loose;

  /// Giữ bản đầu, bỏ theo dõi các bản còn lại — kèm hoàn tác vì "bản nào là
  /// bản gốc" là phán đoán của máy, sai thì người dùng phải lấy lại được.
  Future<void> _dedupe(BuildContext context, DuplicateGroup g) async {
    final messenger = ScaffoldMessenger.of(context);
    final store = LibraryStore.instance;
    final extras = g.items.skip(1).toList();
    for (final m in extras) {
      await store.toggle(m);
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text('Đã bỏ ${extras.length} bản trùng của "${g.title}".'),
        action: SnackBarAction(
          label: 'Hoàn tác',
          onPressed: () async {
            for (final m in extras) {
              if (!store.isFollowed(m.id)) await store.toggle(m);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final gutter = _gutter(context);

    return SafeArea(
      // Đọc `items` PHẢI nằm trong builder: tính ngoài thì tủ đổi mà màn này
      // vẫn hiện danh sách cũ (builder chạy lại nhưng đọc biến đã chốt).
      child: ListenableBuilder(
        listenable: LibraryStore.instance,
        builder: (context, _) {
          final items = LibraryStore.instance.items;
          final groups = findDuplicates(items);
          return ContentWidth(
            maxWidth: 900,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                gutter,
                AppSpace.loose,
                gutter,
                AppSpace.page,
              ),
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
                  EmptyView(
                    icon: Icons.content_copy_outlined,
                    message: 'Tủ truyện trống.',
                    hint: 'Theo dõi vài truyện để kiểm tra trùng.',
                    action: onExplore == null
                        ? null
                        : FilledButton.tonalIcon(
                            onPressed: onExplore,
                            icon: const Icon(Icons.explore_outlined),
                            label: const Text('Tìm truyện để đọc'),
                          ),
                  )
                else if (groups.isEmpty)
                  EmptyView(
                    icon: Icons.verified_outlined,
                    message: 'Không phát hiện mục trùng.',
                    hint: 'Đã rà ${items.length} truyện trong tủ.',
                    action: onOpenLibrary == null
                        ? null
                        : FilledButton.tonalIcon(
                            onPressed: onOpenLibrary,
                            icon: const Icon(Icons.auto_stories_outlined),
                            label: const Text('Về tủ truyện'),
                          ),
                  )
                else ...[
                  SectionHeader(
                    title: 'Nhóm trùng',
                    trailingText: '${groups.length} nhóm',
                  ),
                  for (final g in groups)
                    _DuplicateTile(
                      group: g,
                      onDedupe: () => _dedupe(context, g),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DuplicateTile extends StatelessWidget {
  final DuplicateGroup group;
  final VoidCallback onDedupe;
  const _DuplicateTile({required this.group, required this.onDedupe});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final compact = !Breakpoints.isWide(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.normal),
      child: GlassCard(
        padding: const EdgeInsets.all(AppSpace.normal),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: p.warn, size: 20),
            const SizedBox(width: AppSpace.normal),
            Expanded(
              child: Semantics(
                label: '${group.title}, ${group.count} bản trùng trong tủ',
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.title,
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${group.count} bản trong tủ',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpace.tight),
            // Màn này từng chỉ là bảng báo cáo: thấy trùng rồi vẫn phải sang
            // tủ, tự tìm, tự bỏ theo dõi từng bản. Dọn ngay tại dòng.
            if (compact)
              IconButton.outlined(
                tooltip: 'Giữ 1 bản, bỏ ${group.count - 1} bản còn lại',
                onPressed: onDedupe,
                icon: const Icon(Icons.cleaning_services_outlined, size: 18),
              )
            else
              OutlinedButton.icon(
                onPressed: onDedupe,
                icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                label: const Text('Giữ 1 bản'),
              ),
          ],
        ),
      ),
    );
  }
}

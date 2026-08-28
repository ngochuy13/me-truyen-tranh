import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../services/manga_api.dart';
import '../services/storage/history_store.dart';
import '../services/storage/library_store.dart';
import '../theme/tokens.dart';
import '../utils/responsive.dart';
import '../widgets/manga_cover.dart';
import '../widgets/manga_cover_cell.dart';
import '../widgets/section_header.dart';
import '../widgets/skeleton.dart';
import '../widgets/status_views.dart';
import 'detail_page.dart';
import 'reader_page.dart';

class LibraryPage extends StatefulWidget {
  final MangaApi api;

  /// Đường thoát khi tủ rỗng: đưa thẳng sang tab duyệt truyện.
  ///
  /// Màn rỗng chỉ có một câu "chưa có gì" là ngõ cụt — người dùng phải tự đoán
  /// tab nào có truyện để thêm. Shell truyền hàm chuyển tab xuống đây.
  final VoidCallback? onExplore;

  const LibraryPage({super.key, required this.api, this.onExplore});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  /// Lề ngang: desktop thoáng, điện thoại sát mép hơn để bìa còn chỗ thở.
  double _gutter(BuildContext context) =>
      Breakpoints.isWide(context) ? AppSpace.page : AppSpace.loose;

  @override
  Widget build(BuildContext context) {
    final gutter = _gutter(context);
    return SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge([
          LibraryStore.instance,
          HistoryStore.instance,
        ]),
        builder: (context, _) {
          final library = LibraryStore.instance;
          final history = HistoryStore.instance;
          // `&&` cũ: tủ xong mà lịch sử chưa thì màn vẽ luôn phần "Tiếp tục
          // đọc" rỗng rồi mới nhảy số — chờ cả hai.
          if (!library.loaded || !history.loaded) {
            return _LibrarySkeleton(gutter: gutter);
          }
          return ContentWidth(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      gutter,
                      AppSpace.loose,
                      gutter,
                      0,
                    ),
                    child: Text(
                      'Tủ truyện',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                ),
                if (history.entries.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: _headerPad(gutter),
                      child: SectionHeader(
                        title: 'Tiếp tục đọc',
                        trailingText: '${history.entries.length} truyện',
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  SliverList.builder(
                    itemCount: history.entries.length,
                    itemBuilder: (context, i) {
                      final e = history.entries[i];
                      return Dismissible(
                        // Khoá theo id truyện, không theo vị trí: danh sách sắp
                        // theo lần đọc gần nhất nên vị trí đổi sau mỗi lần đọc.
                        key: ValueKey('history-${e.mangaId}'),
                        direction: DismissDirection.endToStart,
                        background: _dismissBackground(context),
                        onDismissed: (_) => _forget(e),
                        child: _ContinueTile(
                          entry: e,
                          onTap: () => _continue(e),
                        ),
                      );
                    },
                  ),
                ],
                SliverToBoxAdapter(
                  child: Padding(
                    padding: _headerPad(gutter),
                    child: SectionHeader(
                      title: 'Tủ truyện',
                      trailingText: library.items.isEmpty
                          ? null
                          : '${library.items.length} truyện',
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (library.items.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyView(
                      icon: Icons.favorite_border,
                      message: 'Chưa có truyện nào được theo dõi.',
                      hint: 'Mở một truyện và bấm icon trái tim để lưu vào tủ.',
                      action: widget.onExplore == null
                          ? null
                          : FilledButton.tonalIcon(
                              onPressed: widget.onExplore,
                              icon: const Icon(Icons.explore_outlined),
                              label: const Text('Tìm truyện để đọc'),
                            ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      gutter,
                      0,
                      gutter,
                      AppSpace.section,
                    ),
                    sliver: SliverGrid(
                      gridDelegate: _gridDelegate(context),
                      delegate: SliverChildBuilderDelegate((context, i) {
                        final m = library.items[i];
                        return MangaCoverCell(
                          manga: m,
                          onTap: () => _openDetail(m),
                        );
                      }, childCount: library.items.length),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Lề của mỗi tiêu đề mục — cùng một hằng cho mọi mục để chúng thẳng hàng
  /// với tiêu đề trang.
  EdgeInsets _headerPad(double gutter) =>
      EdgeInsets.fromLTRB(gutter, AppSpace.section, gutter, AppSpace.tight);

  /// Ô bìa: hẹp thì để bìa to cho dễ nhìn trên điện thoại, rộng thì thu nhỏ để
  /// một màn chứa được nhiều truyện hơn thay vì kéo dãn từng ô.
  SliverGridDelegate _gridDelegate(BuildContext context) {
    final wide = Breakpoints.isWide(context);
    return SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: wide ? 150 : 130,
      mainAxisSpacing: AppSpace.loose,
      crossAxisSpacing: AppSpace.loose,
      childAspectRatio: 0.6,
    );
  }

  Widget _dismissBackground(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.section),
      color: scheme.errorContainer,
      child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
    );
  }

  /// Bỏ một mục khỏi "Tiếp tục đọc", kèm nút hoàn tác — vuốt nhầm không được
  /// làm mất tiến độ đọc.
  Future<void> _forget(HistoryEntry e) async {
    final messenger = ScaffoldMessenger.of(context);
    final removed = await HistoryStore.instance.remove(e.mangaId);
    if (removed == null || !mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text('Đã bỏ "${removed.mangaTitle}" khỏi mục đang đọc.'),
        action: SnackBarAction(
          label: 'Hoàn tác',
          onPressed: () => HistoryStore.instance.restore(removed),
        ),
      ),
    );
  }

  void _openDetail(Manga m) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailPage(api: widget.api, mangaId: m.id),
      ),
    );
  }

  Future<void> _continue(HistoryEntry e) async {
    try {
      final chapters = await widget.api.fetchChapters(e.mangaId);
      final manga = Manga(
        id: e.mangaId,
        title: e.mangaTitle,
        coverUrl: e.coverUrl,
      );
      if (!mounted) return;
      if (chapters.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không còn chương nào để đọc.')),
        );
        return;
      }
      // Index lưu trong lịch sử chỉ đúng với danh sách chương LÚC ĐÓ: nguồn ra
      // thêm chương là mọi index xê dịch. Tìm theo id trước, index chỉ là
      // phương án cuối.
      final byId = chapters.indexWhere((c) => c.id == e.chapterId);
      final idx = byId >= 0
          ? byId
          : e.chapterIndex.clamp(0, chapters.length - 1);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ReaderPage(
            api: widget.api,
            manga: manga,
            chapters: chapters,
            initialIndex: idx,
            initialPage: e.pageIndex,
          ),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Không mở được truyện: $err')));
    }
  }
}

/// Khung tủ truyện lúc đang đọc file lưu: tiêu đề + vài dòng đang đọc + lưới
/// bìa, đúng dáng bản thật để lúc dữ liệu về trang không nhảy.
class _LibrarySkeleton extends StatelessWidget {
  final double gutter;
  const _LibrarySkeleton({required this.gutter});

  @override
  Widget build(BuildContext context) {
    return ContentWidth(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(gutter, AppSpace.loose, gutter, 0),
        children: [
          const SkeletonBox(width: 160, height: 26),
          const SizedBox(height: AppSpace.section),
          const SkeletonBox(width: 110, height: 16),
          const SizedBox(height: AppSpace.normal),
          for (var i = 0; i < 2; i++) ...[
            const _ContinueTileSkeleton(),
            const SizedBox(height: AppSpace.tight),
          ],
          const SizedBox(height: AppSpace.loose),
          const SkeletonBox(width: 110, height: 16),
          const SizedBox(height: AppSpace.normal),
          GridSkeleton(
            columns: Breakpoints.isWide(context) ? 5 : 3,
            rows: 2,
            padding: EdgeInsets.zero,
            aspectRatio: 0.6,
          ),
        ],
      ),
    );
  }
}

class _ContinueTileSkeleton extends StatelessWidget {
  const _ContinueTileSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        CoverSkeleton(width: 44, height: 60),
        SizedBox(width: AppSpace.loose),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 180, height: 14),
              SizedBox(height: AppSpace.tight),
              SkeletonBox(width: 120, height: 11),
            ],
          ),
        ),
      ],
    );
  }
}

class _ContinueTile extends StatelessWidget {
  final HistoryEntry entry;
  final VoidCallback onTap;
  const _ContinueTile({required this.entry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final progress = '${entry.chapterTitle} · Trang ${entry.pageIndex + 1}';
    // Gộp tên truyện + tiến độ thành một nút cho trình đọc màn hình: đọc riêng
    // từng dòng thì người dùng nghe "Trang 12" mà không biết của truyện nào.
    return Semantics(
      button: true,
      label: 'Đọc tiếp ${entry.mangaTitle}',
      value: progress,
      excludeSemantics: true,
      child: ListTile(
        onTap: onTap,
        leading: SizedBox(
          width: 44,
          height: 60,
          child: MangaCover(url: entry.coverUrl),
        ),
        title: Text(
          entry.mangaTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          progress,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: p.textFaint),
        ),
        trailing: const Icon(Icons.play_circle_outline),
      ),
    );
  }
}

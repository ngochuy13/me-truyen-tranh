import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../services/manga_api.dart';
import '../services/source/manga_source.dart';
import '../services/storage/history_store.dart';
import '../services/storage/library_store.dart';
import '../theme/tokens.dart';
import '../widgets/manga_cover.dart';
import '../widgets/manga_cover_cell.dart';
import '../widgets/status_views.dart';
import 'detail_page.dart';
import 'reader_page.dart';

class LibraryPage extends StatefulWidget {
  final MangaApi api;
  const LibraryPage({super.key, required this.api});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  @override
  Widget build(BuildContext context) {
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
          if (!library.loaded || !history.loaded) return const LoadingView();
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.page,
                    AppSpace.loose,
                    AppSpace.page,
                    0,
                  ),
                  child: Text(
                    'Tủ truyện',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
              ),
              if (history.entries.isNotEmpty) ...[
                SliverToBoxAdapter(child: _sectionTitle('Tiếp tục đọc')),
                SliverList.builder(
                  itemCount: history.entries.length,
                  itemBuilder: (context, i) => _ContinueTile(
                    entry: history.entries[i],
                    onTap: () => _continue(history.entries[i]),
                  ),
                ),
              ],
              SliverToBoxAdapter(
                child: _sectionTitle('Tủ truyện (${library.items.length})'),
              ),
              if (library.items.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyView(
                    icon: Icons.favorite_border,
                    message: 'Chưa có truyện nào được theo dõi.',
                    hint: 'Mở một truyện và bấm icon trái tim để lưu vào tủ.',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.page,
                  ),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 150,
                          mainAxisSpacing: AppSpace.loose,
                          crossAxisSpacing: AppSpace.loose,
                          childAspectRatio: 0.6,
                        ),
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
          );
        },
      ),
    );
  }

  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.page,
      AppSpace.section,
      AppSpace.page,
      AppSpace.tight,
    ),
    child: Text(t, style: Theme.of(context).textTheme.titleMedium),
  );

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

class _ContinueTile extends StatelessWidget {
  final HistoryEntry entry;
  final VoidCallback onTap;
  const _ContinueTile({required this.entry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListTile(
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
        '${entry.chapterTitle} · Trang ${entry.pageIndex + 1}',
        style: TextStyle(color: p.textFaint),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (entry.sourceId != null) _SourceBadge(sourceId: entry.sourceId!),
          const SizedBox(width: AppSpace.tight),
          const Icon(Icons.play_circle_outline),
        ],
      ),
    );
  }
}

/// Nhãn nhỏ cho biết mục "Tiếp tục đọc" này thuộc nguồn nào — nhiều nguồn có
/// cùng id truyện riêng, badge để người dùng không nhầm lẫn đang đọc tiếp từ
/// đâu. Không tìm được nguồn thì ẩn (mục cũ trước khi lưu sourceId).
class _SourceBadge extends StatelessWidget {
  final String sourceId;
  const _SourceBadge({required this.sourceId});

  @override
  Widget build(BuildContext context) {
    final s = SourceRegistry.byId(sourceId);
    // byId trả về fallback cho id không nhận — nếu không khớp, đừng vẽ badge
    // giả gây hiểu lầm, chỉ dán nhãn bằng chính id.
    final label = s.id == sourceId ? s.label : sourceId;
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.tight),
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppControl.pillRadius),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, color: p.accentOnSurface),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../services/manga_api.dart';
import '../services/storage/history_store.dart';
import '../services/storage/library_store.dart';
import '../theme/tokens.dart';
import '../widgets/manga_cover.dart';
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
          if (!library.loaded && !history.loaded) return const LoadingView();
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
                      return _CoverCell(manga: m, onTap: () => _openDetail(m));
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
      final idx = e.chapterIndex.clamp(0, chapters.length - 1);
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
        'Chương ${entry.chapterTitle} · Trang ${entry.pageIndex + 1}',
        style: TextStyle(color: p.textFaint),
      ),
      trailing: const Icon(Icons.play_circle_outline),
    );
  }
}

class _CoverCell extends StatelessWidget {
  final Manga manga;
  final VoidCallback onTap;
  const _CoverCell({required this.manga, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppControl.radius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: MangaCover(
              url: manga.coverUrl,
              width: double.infinity,
              radius: AppControl.radius,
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

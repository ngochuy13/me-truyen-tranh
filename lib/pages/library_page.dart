import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../services/manga_api.dart';
import '../services/new_chapters.dart';
import '../services/source/manga_source.dart';
import '../services/storage/history_store.dart';
import '../services/storage/library_store.dart';
import '../services/storage/view_mode.dart';
import '../theme/tokens.dart';
import '../utils/responsive.dart';
import '../widgets/manga_cover.dart';
import '../widgets/manga_cover_cell.dart';
import '../widgets/manga_tile.dart';
import '../widgets/section_header.dart';
import '../widgets/skeleton.dart';
import '../widgets/status_views.dart';
import '../widgets/view_mode_button.dart';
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
  /// Từ đây trở lên mới hiện ô tìm. Dưới ngưỡng này cả tủ nằm gọn trong một
  /// màn — thêm ô tìm chỉ là một hàng chiếm chỗ không ai dùng.
  static const int _searchThreshold = 8;

  final TextEditingController _search = TextEditingController();
  String _query = '';

  /// Có đang mở nhóm "Đã ẩn" ra xem không.
  bool _showHidden = false;

  /// Lượt soát chương mới — chạy ngầm sau khi lịch sử đã nạp xong.
  late final NewChapterChecker _checker = NewChapterChecker(
    store: HistoryStore.instance,
    probe: (mangaId) async => (await widget.api.fetchChapters(mangaId)).length,
  );

  @override
  void initState() {
    super.initState();
    // Lưới/danh sách là lựa chọn dùng chung với Truyện mới và Tìm kiếm.
    ViewModeStore.instance.mode.addListener(_onViewModeChanged);
    _checkNewChapters();
  }

  /// Đi hỏi các nguồn xem truyện nào ra thêm chương.
  ///
  /// Chạy ngầm và nuốt lỗi: không soát được thì màn hình vẫn y nguyên, người
  /// dùng không mất gì. Kho tự báo listener nên danh sách vẽ lại một mình; bộ
  /// soát tự siết TTL nên gọi thoải mái mỗi lần mở tab.
  Future<void> _checkNewChapters() async {
    final history = HistoryStore.instance;
    if (!history.loaded) await history.load();
    if (!mounted) return;
    await _checker.run();
  }

  @override
  void dispose() {
    ViewModeStore.instance.mode.removeListener(_onViewModeChanged);
    _search.dispose();
    super.dispose();
  }

  void _onViewModeChanged() {
    if (mounted) setState(() {});
  }

  /// Lề ngang: desktop thoáng, điện thoại sát mép hơn để bìa còn chỗ thở.
  double _gutter(BuildContext context) =>
      Breakpoints.isWide(context) ? AppSpace.page : AppSpace.loose;

  /// Lọc theo tên **và tác giả**: nhớ mặt tác giả mà quên tên truyện là
  /// chuyện thường với truyện dài tập.
  List<Manga> _filtered(List<Manga> items) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return items;
    return [
      for (final m in items)
        if (m.title.toLowerCase().contains(q) ||
            m.authors.any((a) => a.toLowerCase().contains(q)))
          m,
    ];
  }

  void _clearQuery() {
    _search.clear();
    setState(() => _query = '');
  }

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
          final shelf = _filtered(library.items);
          final listMode =
              ViewModeStore.instance.mode.value == MangaViewMode.list;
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
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Tủ truyện',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                        if (library.items.isNotEmpty) const ViewModeButton(),
                      ],
                    ),
                  ),
                ),
                // Giữ khối này khi danh sách rỗng mà vẫn còn truyện đang ẩn:
                // ẩn hết rồi mà thanh "Đang ẩn" cũng biến mất thì không còn lối
                // nào lấy lại đồ đã giấu.
                if (history.entries.isNotEmpty || history.hiddenCount > 0) ...[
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
                  if (history.hiddenCount > 0)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: gutter),
                        child: _hiddenBar(history.hiddenCount),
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
                        onDismissed: (_) => _hide(e),
                        child: _ContinueTile(
                          entry: e,
                          onTap: () => _continue(e),
                        ),
                      );
                    },
                  ),
                  if (_showHidden) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: _headerPad(gutter),
                        child: SectionHeader(
                          title: 'Đã ẩn',
                          trailingText: '${history.hiddenCount} truyện',
                          padding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    SliverList.builder(
                      itemCount: history.hiddenEntries.length,
                      itemBuilder: (context, i) {
                        final e = history.hiddenEntries[i];
                        return _ContinueTile(
                          entry: e,
                          onTap: () => _continue(e),
                          onRestore: () => _restore(e),
                        );
                      },
                    ),
                  ],
                ],
                SliverToBoxAdapter(
                  child: Padding(
                    padding: _headerPad(gutter),
                    child: SectionHeader(
                      title: 'Tủ truyện',
                      trailingText: _shelfCountLabel(
                        shown: shelf.length,
                        total: library.items.length,
                      ),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (library.items.length >= _searchThreshold)
                  SliverToBoxAdapter(child: _searchField(gutter)),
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
                else if (shelf.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyView(
                      icon: Icons.search_off_rounded,
                      message: 'Không có truyện nào khớp "$_query".',
                      hint: 'Tìm theo tên truyện hoặc tên tác giả.',
                      action: TextButton.icon(
                        onPressed: _clearQuery,
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('Xoá từ khoá'),
                      ),
                    ),
                  )
                else if (listMode)
                  SliverList.separated(
                    itemCount: shelf.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, indent: AppSpace.page),
                    itemBuilder: (context, i) => MangaTile(
                      manga: shelf[i],
                      onTap: () => _openDetail(shelf[i]),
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
                        final m = shelf[i];
                        return MangaCoverCell(
                          manga: m,
                          onTap: () => _openDetail(m),
                        );
                      }, childCount: shelf.length),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Ô tìm trong tủ. Lọc tại chỗ trên danh sách đã có sẵn trong bộ nhớ nên
  /// không cần debounce — gõ tới đâu lọc tới đó.
  Widget _searchField(double gutter) => Padding(
    padding: EdgeInsets.fromLTRB(gutter, 0, gutter, AppSpace.normal),
    child: TextField(
      controller: _search,
      onChanged: (v) => setState(() => _query = v),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Tìm trong tủ…',
        prefixIcon: const Icon(Icons.search, size: AppControl.iconSize),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Xoá từ khoá',
                icon: const Icon(Icons.close_rounded),
                onPressed: _clearQuery,
              ),
      ),
    ),
  );

  /// "12 truyện" khi xem hết, "3 / 12 truyện" khi đang lọc — con số phải nói
  /// được là đang nhìn một phần, nếu không người dùng tưởng tủ mất truyện.
  String? _shelfCountLabel({required int shown, required int total}) {
    if (total == 0) return null;
    return shown == total ? '$total truyện' : '$shown / $total truyện';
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

  /// Nền lộ ra khi vuốt — có **chữ** chứ không mỗi icon: người vuốt nửa chừng
  /// cần biết chắc mình đang ẩn chứ không phải xoá mất chỗ đọc dở.
  Widget _dismissBackground(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.section),
      color: scheme.errorContainer,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.visibility_off_outlined, color: scheme.onErrorContainer),
          const SizedBox(width: AppSpace.tight),
          Text(
            'Ẩn',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: scheme.onErrorContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  /// Thanh "Đang ẩn N truyện" — lối vào duy nhất để lấy lại đồ đã giấu, nên nó
  /// phải nằm ngay trên danh sách chứ không nấp trong menu cài đặt.
  Widget _hiddenBar(int count) {
    final p = context.palette;
    return Row(
      children: [
        Icon(Icons.visibility_off_outlined, size: 16, color: p.textFaint),
        const SizedBox(width: AppSpace.tight + 2),
        Expanded(
          child: Text(
            'Đang ẩn $count truyện',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: p.textFaint),
          ),
        ),
        TextButton(
          onPressed: () => setState(() => _showHidden = !_showHidden),
          child: Text(_showHidden ? 'Thu lại' : 'Xem'),
        ),
      ],
    );
  }

  /// Giấu một truyện khỏi "Tiếp tục đọc", kèm nút hoàn tác.
  ///
  /// Giấu chứ không xoá: chỗ đọc dở còn nguyên, đổi ý là đọc tiếp đúng trang
  /// cũ. Xoá hẳn thì máy kia vẫn giữ bản cũ và dựng truyện đó dậy ở vòng đồng
  /// bộ sau — dọn mãi không sạch.
  Future<void> _hide(HistoryEntry e) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await HistoryStore.instance.setHidden(e.mangaId, true)) return;
    if (!mounted) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Đã ẩn "${e.mangaTitle}" khỏi mục đang đọc.'),
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () => _restore(e),
          ),
        ),
      );
  }

  /// Hiện lại một truyện đã giấu.
  Future<void> _restore(HistoryEntry e) =>
      HistoryStore.instance.setHidden(e.mangaId, false);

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
      // Mở ra là đã nhìn thấy chỗ mới — tắt huy hiệu ngay, không đợi đọc xong
      // chương. Huy hiệu đỏ mãi sau khi đã xem thì lần sau không ai tin nó.
      if (chapters.isNotEmpty) {
        await HistoryStore.instance.noteLatest(e.mangaId, chapters.length);
        await HistoryStore.instance.markSeen(e.mangaId);
      }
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

  /// Có thì hàng này thuộc nhóm "Đã ẩn": mờ đi và đổi mũi tên phát thành nút
  /// hiện lại. Hàng ẩn không vuốt được nữa — vuốt tiếp thì ẩn cái đã ẩn.
  final VoidCallback? onRestore;

  const _ContinueTile({
    required this.entry,
    required this.onTap,
    this.onRestore,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fresh = entry.freshChapters;
    final progress = '${entry.chapterTitle} · Trang ${entry.pageIndex + 1}';
    // Gộp tên truyện + tiến độ thành một nút cho trình đọc màn hình: đọc riêng
    // từng dòng thì người dùng nghe "Trang 12" mà không biết của truyện nào.
    return Semantics(
      button: true,
      label: 'Đọc tiếp ${entry.mangaTitle}',
      // Chấm đỏ là thứ vô hình với trình đọc màn hình nếu không nói ra — ô này
      // đã `excludeSemantics` nên phải gộp vào chính câu mô tả.
      value: fresh > 0 ? '$fresh chương mới · $progress' : progress,
      excludeSemantics: true,
      child: Opacity(
        opacity: onRestore == null ? 1 : 0.6,
        child: ListTile(
          onTap: onTap,
          leading: SizedBox(
            width: 44,
            height: 60,
            child: MangaCover(url: entry.coverUrl),
          ),
          title: Row(
            children: [
              Flexible(
                child: Text(
                  entry.mangaTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (fresh > 0) ...[
                const SizedBox(width: AppSpace.tight),
                _FreshPill(count: fresh),
              ],
            ],
          ),
          subtitle: Text(
            progress,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.textFaint),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Cùng một truyện ở hai nguồn là hai mục khác nhau — không dán
              // nhãn nguồn thì người dùng không biết mình đọc tiếp từ đâu.
              if (entry.sourceId != null)
                _SourceBadge(sourceId: entry.sourceId!),
              const SizedBox(width: AppSpace.tight),
              if (onRestore == null)
                const Icon(Icons.play_circle_outline)
              else
                IconButton(
                  tooltip: 'Hiện lại',
                  icon: const Icon(Icons.visibility_outlined),
                  onPressed: onRestore,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Viên "N chương mới" — thứ duy nhất trong dòng dùng màu nền đặc, vì nó là lý
/// do người dùng mở lại tab này.
class _FreshPill extends StatelessWidget {
  final int count;
  const _FreshPill({required this.count});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$count mới',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: scheme.onPrimary,
          fontWeight: FontWeight.w600,
        ),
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

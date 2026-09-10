import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/api_types.dart';
import '../models/manga.dart';
import '../services/aggregate/active_sources.dart';
import '../services/aggregate/aggregated_manga.dart';
import '../services/aggregate/multi_source_feed.dart';
import '../services/source/manga_source.dart';
import '../services/manga_api.dart';
import '../services/storage/search_history_store.dart';
import '../services/storage/view_mode.dart';
import '../theme/tokens.dart';
import '../utils/cover_prefetch.dart';
import '../utils/responsive.dart';
import '../widgets/load_more_footer.dart';
import '../widgets/manga_card.dart';
import '../widgets/manga_tile.dart';
import '../widgets/search/history_chip.dart';
import '../widgets/search/hot_manga_card.dart';
import '../widgets/section_header.dart';
import '../widgets/skeleton.dart';
import '../widgets/status_views.dart';
import '../widgets/view_mode_button.dart';
import 'detail_page.dart';

/// Màn Tìm kiếm — search-as-you-type, lịch sử + "Đọc nhiều" khi query rỗng.
class SearchPage extends StatefulWidget {
  final MangaApi api;
  const SearchPage({super.key, required this.api});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();

  Timer? _debounce;
  final SearchHistoryStore _history = SearchHistoryStore.instance;

  String _query = '';

  /// Số thứ tự lượt tìm — chỉ lượt mới nhất được phép ghi vào state.
  ///
  /// So `_query` không đủ: gõ "one" → xoá → gõ lại "one" là hai request cùng
  /// từ khoá, request cũ về sau sẽ nối kết quả trùng vào danh sách mới.
  int _generation = 0;

  /// Ô tìm có chữ hay không — chỉ để bật/tắt nút xoá, cập nhật ngay theo phím
  /// chứ không đợi hết debounce (nút xoá hiện trễ 350ms trông như treo).
  bool _hasText = false;

  final List<Manga> _results = [];
  late final List<MangaSource> _sources = ActiveSources.instance.list;
  late final AggregatedManga _aggregated = AggregatedManga(
    api: widget.api,
    sources: _sources,
    preferred: widget.api.source,
  );

  /// Lượt gom của từ khoá hiện tại. Đổi từ khoá là dựng bộ mới: con trỏ trang
  /// của từng nguồn và bộ nhớ "đã phát truyện nào" đều thuộc về từ khoá cũ.
  MultiSourceFeed? _feed;

  int _page = 0;
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = true;
  bool _error = false;

  /// Danh sách "Đọc nhiều" — rỗng khi nguồn không hỗ trợ sắp xếp.
  final List<Manga> _hot = [];
  bool _hotLoading = false;


  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    // Đổi nguồn ở bất kỳ đâu → nạp lại "Đọc nhiều" của nguồn mới.
    widget.api.sourceListenable.addListener(_onSourceChanged);
    ViewModeStore.instance.mode.addListener(_onViewModeChanged);
    _loadHot();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.api.sourceListenable.removeListener(_onSourceChanged);
    ViewModeStore.instance.mode.removeListener(_onViewModeChanged);
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onViewModeChanged() {
    if (mounted) setState(() {});
  }

  void _onSourceChanged() {
    if (!mounted) return;
    _loadHot();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 400) {
      _loadMore();
    }
  }

  /// Debounce 350ms rồi mới gõ chữ lên mạng — gõ nhanh không spam request.
  void _onChanged(String value) {
    final has = value.isNotEmpty;
    // Chỉ rebuild khi *đổi* trạng thái rỗng/có chữ, không phải mỗi phím.
    if (has != _hasText) setState(() => _hasText = has);

    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final q = value.trim();
      if (q == _query) return;
      setState(() {
        _query = q;
        _feed = q.isEmpty ? null : _aggregated.search(q);
      });
      if (q.isEmpty) {
        _resetResults();
      } else {
        _search(reset: true);
      }
    });
  }

  void _resetResults() {
    setState(() {
      _page = 0;
      _results.clear();
      _hasMore = true;
      _error = false;
      _loading = false;
    });
  }

  /// Về trạng thái "gợi ý" (lịch sử + đọc nhiều) và trả con trỏ về ô nhập.
  void _clearQuery() {
    _debounce?.cancel();
    _controller.clear();
    _generation++; // vứt kết quả của lượt đang bay
    setState(() {
      _query = '';
      _hasText = false;
    });
    _resetResults();
  }

  Future<void> _search({bool reset = false}) async {
    final q = _query;
    final gen = ++_generation;
    setState(() {
      _loading = reset;
      _loadingMore = !reset;
      _error = false;
    });
    try {
      final next = _page + 1;
      final feed = _feed;
      if (feed == null) return;
      if (reset) feed.reset();
      final list = await feed.nextBatch();
      if (!mounted || gen != _generation) return; // kết quả đã cũ
      setState(() {
        _page = next;
        _results.addAll(list);
        // Bộ gom chỉ trả rỗng khi đã vét sạch mọi nguồn, không cần đoán theo
        // độ dài trang như hồi một nguồn.
        _hasMore = list.isNotEmpty;
        _loading = false;
        _loadingMore = false;
      });
      prefetchCovers(list, count: 6);
      // Trang 1 trả về mới lưu lịch sử — chỉ ghi khi thật sự có kết quả.
      if (reset && list.isNotEmpty) await _history.add(q);
    } catch (_) {
      if (!mounted || gen != _generation) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = true;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore || _error) return;
    await _search();
  }

  Future<void> _loadHot() async {
    // Chỉ cần MỘT nguồn đang bật sắp xếp được theo lượt theo dõi là dải này có
    // dữ liệu — bộ gom tự loại các nguồn không hiểu bộ lọc.
    const filter = MangaFilter(sort: MangaSort.followedCount);
    if (!_aggregated.anyServes(filter)) return;
    setState(() => _hotLoading = true);
    try {
      final list = await _aggregated.listing(filter).nextBatch();
      if (!mounted) return;
      setState(() {
        _hot
          ..clear()
          ..addAll(list.take(12));
        _hotLoading = false;
      });
      prefetchCovers(_hot, count: 6);
    } catch (_) {
      if (!mounted) return;
      setState(() => _hotLoading = false);
    }
  }

  Future<void> _openKeyword(String q) async {
    _controller.text = q;
    _controller.selection = TextSelection.collapsed(offset: q.length);
    _debounce?.cancel();
    setState(() {
      _query = q;
      _hasText = true;
      _page = 0;
      _results.clear();
      _hasMore = true;
      _error = false;
    });
    await _search(reset: true);
  }

  void _submit(String v) {
    _debounce?.cancel();
    final q = v.trim();
    if (q.isEmpty) {
      _clearQuery();
      return;
    }
    setState(() {
      _query = q;
      _page = 0;
      _results.clear();
      _hasMore = true;
      _error = false;
    });
    _search(reset: true);
  }

  void _openDetail(Manga m) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailPage(
          api: widget.api,
          mangaId: m.id,
          // Mở đúng nguồn truyện đến từ (trang chủ gom nhiều nguồn), kèm các
          // bản trùng để dải chọn nguồn hiện ngay.
          source: m.sourceId.isEmpty
              ? null
              : SourceRegistry.byId(m.sourceId),
          mirrors: m.mirrors,
        ),
      ),
    );
  }

  /// Lề ngang: desktop thoáng, điện thoại sát mép hơn.
  double get _gutter =>
      Breakpoints.isWide(context) ? AppSpace.page : AppSpace.loose;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      // Esc xoá từ khoá trước, chỉ khi ô đã rỗng mới đóng màn — bàn phím rời
      // (iPad/desktop) là đường dùng chính của tìm kiếm.
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_controller.text.isEmpty) {
            Navigator.of(context).maybePop();
          } else {
            _clearQuery();
          }
        },
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Padding(
            padding: const EdgeInsets.only(right: AppSpace.tight),
            child: TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              onSubmitted: _submit,
              decoration: InputDecoration(
                hintText: 'Tìm truyện…',
                border: InputBorder.none,
                suffixIcon: _hasText
                    ? IconButton(
                        tooltip: 'Xoá từ khoá',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: _clearQuery,
                      )
                    : null,
              ),
            ),
          ),
          actions: [
            // Chỉ có nghĩa khi đang có kết quả — lúc còn màn gợi ý thì nút này
            // không đổi được gì trên màn, để đó chỉ gây bấm hụt.
            if (_query.isNotEmpty) const ViewModeButton(),
          ],
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_query.isNotEmpty) return _buildResults();

    // Query rỗng → gợi ý: lịch sử (nếu có) + "Đọc nhiều" (nếu nguồn hỗ trợ).
    return FutureBuilder<List<String>>(
      future: _history.history,
      builder: (context, snap) {
        final history = snap.data ?? const <String>[];
        final showHot = widget.api.sourceSupportsSorting;
        if (history.isEmpty && !showHot) {
          return const EmptyView(
            icon: Icons.search,
            message: 'Gõ từ khoá để tìm truyện.',
            hint: 'Tên truyện, tên tác giả — nguồn nào cũng tìm được.',
          );
        }
        return SingleChildScrollView(
          controller: _scroll,
          padding: EdgeInsets.fromLTRB(
            _gutter,
            AppSpace.loose,
            _gutter,
            AppSpace.loose,
          ),
          child: ContentWidth(
            maxWidth: 1000,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (history.isNotEmpty) ...[
                  SectionHeader(
                    title: 'Lịch sử tìm',
                    seeAllLabel: 'Xoá hết',
                    onSeeAll: () async {
                      await _history.clear();
                      if (mounted) setState(() {});
                    },
                  ),
                  Wrap(
                    spacing: AppSpace.tight,
                    runSpacing: AppSpace.tight,
                    children: [
                      for (var i = 0; i < history.length; i++)
                        HistoryChip(
                          keyword: history[i],
                          onTap: () => _openKeyword(history[i]),
                          onDelete: () async {
                            await _history.removeAt(i);
                            if (mounted) setState(() {});
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.section),
                ],
                if (showHot) ...[
                  const SectionHeader(title: 'Truyện đọc nhiều'),
                  _buildHot(),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHot() {
    if (_hotLoading && _hot.isEmpty) {
      // Skeleton đúng dáng dải card ngang — vòng quay giữa ô 190px không nói
      // được sắp có gì ở đó.
      return SizedBox(
        height: 240,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 4,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpace.loose),
          itemBuilder: (_, _) => const SizedBox(
            width: 118,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CoverSkeleton(width: 118, height: 157),
                SizedBox(height: AppSpace.tight),
                SkeletonBox(height: 13),
                SizedBox(height: 6),
                SkeletonBox(width: 70, height: 11),
              ],
            ),
          ),
        ),
      );
    }
    if (_hot.isEmpty) return const SizedBox.shrink();
    // Dải ngang cuộn được, mỗi card bìa cố định 118×157 — không cần lưới phản
    // ứng (card cỡ cố định trong ô lưới co giãn sẽ vỡ bố cục).
    return SizedBox(
      height: 240,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _hot.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpace.loose),
        itemBuilder: (context, i) =>
            HotMangaCard(manga: _hot[i], onTap: () => _openDetail(_hot[i])),
      ),
    );
  }

  Widget _buildResults() {
    // Bề rộng **nội dung**, không phải bề rộng màn: lưới bị ContentWidth kẹp
    // lại nên đo theo màn là chia thừa một cột vào chỗ không đủ.
    final width = MediaQuery.sizeOf(context).width.clamp(0.0, 1500.0);
    final listMode = ViewModeStore.instance.mode.value == MangaViewMode.list;
    final columns = listMode ? 1 : Breakpoints.coverColumns(width);
    if (_loading && _results.isEmpty) {
      return columns <= 1
          ? const ListSkeleton()
          : GridSkeleton(
              columns: columns,
              aspectRatio: Breakpoints.coverAspectRatio(columns),
            );
    }
    if (_error && _results.isEmpty) {
      return ErrorView(
        message: 'Không tải được kết quả tìm kiếm.',
        onRetry: () => _search(reset: true),
      );
    }
    if (_results.isEmpty) {
      return EmptyView(
        icon: Icons.search_off_rounded,
        message: 'Không tìm thấy truyện nào cho “$_query”.',
        hint: 'Thử từ khoá ngắn hơn, hoặc đổi nguồn ở màn Truyện mới.',
        action: TextButton.icon(
          onPressed: _clearQuery,
          icon: const Icon(Icons.close_rounded),
          label: const Text('Xoá từ khoá'),
        ),
      );
    }
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        if (columns <= 1)
          SliverList.separated(
            itemCount: _results.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, indent: AppSpace.page),
            itemBuilder: (context, i) => MangaTile(
              manga: _results[i],
              onTap: () => _openDetail(_results[i]),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.all(AppSpace.loose),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                childAspectRatio: Breakpoints.coverAspectRatio(columns),
                mainAxisSpacing: AppSpace.loose,
                crossAxisSpacing: AppSpace.loose,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) => MangaPosterCard(
                  manga: _results[i],
                  onTap: () => _openDetail(_results[i]),
                ),
                childCount: _results.length,
              ),
            ),
          ),
        SliverToBoxAdapter(child: _footer()),
      ],
    );
  }

  Widget _footer() {
    if (_error) {
      return LoadMoreFooter.error(
        message: 'Không tải được thêm kết quả.',
        onRetry: _search,
      );
    }
    return LoadMoreFooter(loading: _loadingMore, hasMore: _hasMore);
  }
}

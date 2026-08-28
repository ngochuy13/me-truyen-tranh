import 'dart:async';

import 'package:flutter/material.dart';

import '../models/api_types.dart';
import '../models/manga.dart';
import '../services/manga_api.dart';
import '../services/storage/search_history_store.dart';
import '../theme/tokens.dart';
import '../utils/responsive.dart';
import '../widgets/load_more_footer.dart';
import '../widgets/manga_card.dart';
import '../widgets/manga_tile.dart';
import '../widgets/search/history_chip.dart';
import '../widgets/search/hot_manga_card.dart';
import '../widgets/status_views.dart';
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

  final List<Manga> _results = [];
  int _page = 0;
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = true;
  bool _error = false;

  /// Danh sách "Đọc nhiều" — rỗng khi nguồn không hỗ trợ sắp xếp.
  final List<Manga> _hot = [];
  bool _hotLoading = false;

  static const int _pageSize = 20;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    // Đổi nguồn ở bất kỳ đâu → nạp lại "Đọc nhiều" của nguồn mới.
    widget.api.sourceListenable.addListener(_onSourceChanged);
    _loadHot();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.api.sourceListenable.removeListener(_onSourceChanged);
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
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
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final q = value.trim();
      setState(() {
        _query = q;
      });
      if (q.isEmpty) {
        setState(() {
          _page = 0;
          _results.clear();
          _hasMore = true;
          _error = false;
          _loading = false;
        });
      } else {
        _search(reset: true);
      }
    });
  }

  /// Từ khoá rỗng → reset về trạng thái "gợi ý" (lịch sử + đọc nhiều).
  void _submitEmpty() {
    _debounce?.cancel();
    setState(() {
      _query = '';
      _page = 0;
      _results.clear();
      _hasMore = true;
      _error = false;
      _loading = false;
    });
  }

  Future<void> _search({bool reset = false}) async {
    final q = _query;
    setState(() {
      _loading = reset;
      _loadingMore = !reset;
      _error = false;
    });
    try {
      final next = _page + 1;
      final list = await widget.api.searchManga(q, page: next);
      if (!mounted || _query != q) return;
      setState(() {
        _page = next;
        _results.addAll(list);
        _hasMore = list.length >= _pageSize;
        _loading = false;
        _loadingMore = false;
      });
      // Trang 1 trả về mới lưu lịch sử — chỉ ghi khi thật sự có kết quả.
      if (reset && list.isNotEmpty) await _history.add(q);
    } catch (e) {
      if (!mounted || _query != q) return;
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
    if (!widget.api.sourceSupportsSorting) return;
    setState(() => _hotLoading = true);
    try {
      final filter = MangaFilter(sort: MangaSort.followedCount);
      final list = await widget.api.fetchManga(filter, page: 1);
      if (!mounted) return;
      setState(() {
        _hot
          ..clear()
          ..addAll(list.take(12));
        _hotLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _hotLoading = false);
    }
  }

  Future<void> _openKeyword(String q) async {
    _controller.text = q;
    _controller.selection = TextSelection.collapsed(offset: q.length);
    setState(() {
      _query = q;
      _page = 0;
      _results.clear();
      _hasMore = true;
      _error = false;
    });
    await _search(reset: true);
  }

  void _openDetail(Manga m) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DetailPage(api: widget.api, mangaId: m.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: AppSpace.loose),
          child: TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: _onChanged,
            onSubmitted: (v) {
              _debounce?.cancel();
              final q = v.trim();
              if (q.isEmpty) {
                _submitEmpty();
                return;
              }
              setState(() {
                _query = q;
              });
              _results.clear();
              _page = 0;
              _hasMore = true;
              _search(reset: true);
            },
            decoration: const InputDecoration(
              hintText: 'Tìm truyện…',
              border: InputBorder.none,
            ),
          ),
        ),
      ),
      body: _buildBody(),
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
          );
        }
        return SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(
            AppSpace.page,
            AppSpace.loose,
            AppSpace.page,
            AppSpace.loose,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (history.isNotEmpty) ...[
                _sectionHeader(
                  'Lịch sử tìm',
                  trailing: TextButton(
                    onPressed: () async {
                      await _history.clear();
                      if (mounted) setState(() {});
                    },
                    child: const Text('Xoá hết'),
                  ),
                ),
                const SizedBox(height: AppSpace.normal),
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
                _sectionHeader('Truyện đọc nhiều'),
                const SizedBox(height: AppSpace.normal),
                _buildHot(),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _sectionHeader(String title, {Widget? trailing}) {
    return Row(
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const Spacer(),
        ?trailing,
      ],
    );
  }

  Widget _buildHot() {
    if (_hotLoading && _hot.isEmpty) {
      return const SizedBox(
        height: 190,
        child: Center(child: CircularProgressIndicator()),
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
        itemBuilder: (context, i) => HotMangaCard(
          manga: _hot[i],
          onTap: () => _openDetail(_hot[i]),
        ),
      ),
    );
  }

  Widget _buildResults() {
    if (_loading && _results.isEmpty) return const LoadingView();
    if (_error && _results.isEmpty) {
      return ErrorView(
        message: 'Không tải được kết quả tìm kiếm.',
        onRetry: () => _search(reset: true),
      );
    }
    if (_results.isEmpty) {
      return const EmptyView(
        icon: Icons.search_off,
        message: 'Không tìm thấy truyện nào.',
      );
    }
    final columns = Breakpoints.storyColumns(MediaQuery.sizeOf(context).width);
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
                childAspectRatio: 0.58,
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

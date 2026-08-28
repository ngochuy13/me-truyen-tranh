import 'dart:math' show min;

import 'package:flutter/material.dart';

import '../models/api_types.dart';
import '../models/manga.dart';
import '../services/manga_api.dart';
import '../services/source/manga_source.dart';
import '../theme/tokens.dart';
import '../utils/cover_prefetch.dart';
import '../utils/responsive.dart';
import '../widgets/active_filter_chip.dart';
import '../widgets/collapsing_hero.dart';
import '../widgets/hero_carousel.dart';
import '../widgets/load_more_footer.dart';
import '../widgets/manga_card.dart';
import '../widgets/manga_tile.dart';
import '../widgets/status_views.dart';
import 'detail_page.dart';
import 'home_filter_menu.dart';
import 'search_page.dart';

class HomePage extends StatefulWidget {
  final MangaApi api;
  const HomePage({super.key, required this.api});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ScrollController _scroll = ScrollController();

  MangaFilter _filter = const MangaFilter();
  final List<Manga> _manga = [];
  int _page = 0;
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    // Nguồn đổi ở BẤT KỲ đâu (menu ở đây, hay màn Plugin) đều phải nạp lại —
    // nghe ở một chỗ thay vì bắt từng call site nhớ gọi `_reload`.
    widget.api.sourceListenable.addListener(_reload);
    widget.api.setLang(_filter.lang);
    // Nạp mạng như cũ (nguồn dữ liệu chính) và chạy song song việc đọc cache
    // bền — không await cache trước, không chặn hiển thị (trong test cũng vậy:
    // cache đọc file thật nên không thể chặn luồng init).
    _reload();
    _primeFromCache();
  }

  @override
  void dispose() {
    widget.api.sourceListenable.removeListener(_reload);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 400) {
      _loadMore();
    }
  }

  Future<void> _reload() async {
    setState(() {
      _page = 0;
      _manga.clear();
      _hasMore = true;
      _error = null;
    });
    await _fetch(reset: true);
  }

  /// Đọc cache trang-1 bền (đĩa) **song song** với luồng mạng `_reload`. Chỉ
  /// render nhanh khi mạng chưa kịp có dữ liệu (danh sách còn rỗng) — nếu mạng
  /// về trước rồi thì không xen vào. Đọc phải thật sự có dữ liệu mới chèn;
  /// quá hạn stale thì refresh nền bằng `_fetchSilent`.
  ///
  /// Không await block trên cache ở luồng init: đọc cache là file IO thật
  /// (không resolve qua `pump` trong widget test) — chạy nền để không chặn
  /// hiển thị cũng như không phụ thuộc nó để có feed.
  Future<void> _primeFromCache() async {
    final cached = await widget.api.fetchMangaFromCache(_filter);
    if (!mounted || cached == null || !cached.canRender) return;
    // Mạng đã có dữ liệu rồi — cache không đáng xen (tránh flash lưới).
    if (_manga.isNotEmpty) return;
    setState(() {
      _page = 0;
      _manga.addAll(cached.stories);
      _hasMore = true;
      _error = null;
    });
    prefetchCovers(cached.stories, count: 6);
    if (cached.shouldRefresh(DateTime.now())) _fetchSilent();
  }

  /// Refresh nền trang-1 khi đã render cache cũ — giữ `_manga` đang hiển thị
  /// tới khi dữ liệu mới về, thay hẳn bằng dữ liệu mới để tránh giật.
  Future<void> _fetchSilent() async {
    try {
      final list = await widget.api.fetchManga(_filter, page: 1);
      if (!mounted) return;
      setState(() {
        _page = 1;
        _manga
          ..clear()
          ..addAll(list);
        _hasMore = list.length >= _pageSize;
        _error = null;
      });
      widget.api.writeFeedCache(_filter, list);
      prefetchCovers(list, count: 6);
    } catch (_) {
      // Giữ cache đang hiển thị — refresh nền không được đánh sập feed.
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore || _error != null) return;
    await _fetch();
  }

  Future<void> _fetch({bool reset = false}) async {
    setState(() {
      _loading = reset;
      _loadingMore = !reset;
      _error = null;
    });
    try {
      final next = _page + 1;
      final list = await widget.api.fetchManga(_filter, page: next);
      if (!mounted) return;
      setState(() {
        _page = next;
        _manga.addAll(list);
        _hasMore = list.length >= _pageSize;
        _loading = false;
        _loadingMore = false;
      });
      // Bơm bìa trang vừa về vào cache ảnh trước khi lưới cuộn tới — giảm
      // nháy placeholder khi cuộn nhanh. Trang 1 cũng là bản snapshot cho cache
      // bền (mở lại app lần sau render ngay).
      prefetchCovers(list, count: 6);
      if (next == 1) widget.api.writeFeedCache(_filter, list);
    } catch (e) {
      if (!mounted) return;
      // Lỗi lúc tải thêm cũng phải dừng vòng cuộn: để `_hasMore` bật thì
      // `_onScroll` gọi lại ngay và quay vòng vô hạn trên mạng hỏng.
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = e.toString();
      });
    }
  }

  /// Trang đầy = còn trang sau. Khớp `limit` của backend (MangaDex 20/trang).
  static const int _pageSize = 20;

  /// Mở màn Tìm kiếm riêng — ô nhập ở Home chỉ là cửa vào, search-as-you-type
  /// nằm ở `SearchPage`.
  void _openSearch() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => SearchPage(api: widget.api)));
  }

  void _updateFilter(MangaFilter f) {
    // Ngôn ngữ lọc phải xuống tới backend, nếu không màn chi tiết vẫn kéo
    // chương theo ngôn ngữ cũ và hiện "chưa có chương nào".
    if (f.lang != _filter.lang) widget.api.setLang(f.lang);
    setState(() => _filter = f);
    _reload();
  }

  /// Có chiều lọc nào lệch mặc định không — quyết định hiện dải chip.
  bool get _filterActive =>
      _filter.sort != MangaSort.latestUpdated ||
      _filter.status != MangaStatus.all ||
      _filter.lang != MangaLang.vi;

  /// Xoá hết bộ lọc về mặc định (giữ nguyên nguồn — nguồn là lựa chọn đứng
  /// riêng, không phải chiều lọc).
  void _resetFilters() => _updateFilter(const MangaFilter());

  /// Mỗi chiều lọc đang active thành một chip xoá được + một chip "Xoá tất cả".
  List<Widget> _activeFilterChips(BuildContext context) => [
    if (_filter.sort != MangaSort.latestUpdated)
      ActiveFilterChip(
        label: _filter.sort.label,
        onClear: () =>
            _updateFilter(_filter.copyWith(sort: MangaSort.latestUpdated)),
      ),
    if (_filter.status != MangaStatus.all)
      ActiveFilterChip(
        label: _filter.status.label,
        onClear: () => _updateFilter(_filter.copyWith(status: MangaStatus.all)),
      ),
    if (_filter.lang != MangaLang.vi)
      ActiveFilterChip(
        label: _filter.lang.label,
        onClear: () => _updateFilter(_filter.copyWith(lang: MangaLang.vi)),
      ),
    if (_filterActive)
      ActiveFilterChip(label: 'Xoá tất cả', onClear: _resetFilters),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.page,
              AppSpace.loose,
              AppSpace.page,
              AppSpace.tight,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Truyện mới',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                _SourceHealthBadge(api: widget.api, onRetry: _reload),
              ],
            ),
          ),
          _buildSearch(context),
          _buildFilters(context),
          const Divider(height: 1),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildSearch(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        0,
        AppSpace.page,
        AppSpace.normal,
      ),
      // Ô nhập "giả" chỉ để bấm mở màn Tìm kiếm thật (`SearchPage`).
      child: TextField(
        readOnly: true,
        onTap: _openSearch,
        decoration: const InputDecoration(
          hintText: 'Tìm truyện…',
          prefixIcon: Icon(Icons.search),
        ),
      ),
    );
  }

  Widget _buildFilters(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        0,
        AppSpace.page,
        AppSpace.normal,
      ),
      child: Wrap(
        spacing: AppSpace.tight,
        runSpacing: AppSpace.tight,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _sourceMenu(context),
          _sortMenu(context),
          _statusMenu(context),
          _langMenu(context),
          for (final chip in _activeFilterChips(context)) chip,
        ],
      ),
    );
  }

  Widget _sourceMenu(BuildContext context) {
    return ValueListenableBuilder<MangaSource>(
      valueListenable: widget.api.sourceListenable,
      builder: (context, current, _) => FilterMenu(
        icon: Icons.public,
        label: current.label,
        onSelected: (v) => widget.api.switchSource(v as MangaSource),
        items: [
          for (final s in widget.api.sources)
            PopupMenuItem(
              value: s,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FilterMenuRow(label: s.label, selected: current == s),
                  Text(
                    s.host,
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _sortMenu(BuildContext context) {
    return FilterMenu(
      icon: Icons.swap_vert,
      label: _filter.sort.label,
      onSelected: (s) {
        if (s != _filter.sort) {
          _updateFilter(_filter.copyWith(sort: s as MangaSort));
        }
      },
      items: [
        for (final s in MangaSort.values)
          PopupMenuItem(
            value: s,
            child: FilterMenuRow(label: s.label, selected: _filter.sort == s),
          ),
      ],
    );
  }

  Widget _statusMenu(BuildContext context) {
    return SegmentedButton<MangaStatus>(
      showSelectedIcon: false,
      segments: [
        for (final s in MangaStatus.values)
          ButtonSegment(value: s, label: Text(s.label)),
      ],
      selected: {_filter.status},
      onSelectionChanged: (sel) {
        final v = sel.first;
        if (v != _filter.status) _updateFilter(_filter.copyWith(status: v));
      },
    );
  }

  Widget _langMenu(BuildContext context) {
    return FilterMenu(
      icon: Icons.language,
      label: _filter.lang.label,
      onSelected: (l) {
        final v = l as MangaLang;
        if (v != _filter.lang) _updateFilter(_filter.copyWith(lang: v));
      },
      items: [
        for (final l in MangaLang.values)
          PopupMenuItem(
            value: l,
            child: FilterMenuRow(label: l.label, selected: _filter.lang == l),
          ),
      ],
    );
  }

  Widget _buildBody() {
    if (_loading && _manga.isEmpty) return const LoadingView();
    if (_error != null && _manga.isEmpty) {
      return ErrorView(message: _error!, onRetry: _reload);
    }
    if (_manga.isEmpty) {
      // Đang lọc mà không khớp thì cho xoá lọc ngay tại chỗ. Không lọc gì mà
      // rỗng mới là feed thật sự trống (đổi nguồn/ngôn ngữ là user muốn vậy).
      if (_filterActive) {
        return EmptyView.noMatches(
          action: OutlinedButton.icon(
            onPressed: _resetFilters,
            icon: const Icon(Icons.filter_alt_off_rounded),
            label: const Text('Xoá bộ lọc'),
          ),
        );
      }
      return EmptyView.noMatches(hint: 'Thử đổi bộ lọc hoặc ngôn ngữ.');
    }
    final columns = Breakpoints.storyColumns(MediaQuery.sizeOf(context).width);
    // Cao đúng một hero (xem _HeroCarousel build): 8 + 176 (PageView) + 8 + 6
    // (hàng chấm) + 2 dự phòng.
    const heroHeight = 200.0;
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        // Hero quay 6 truyện đầu, thu gọn thành thanh khi cuộn xuống.
        SliverPersistentHeader(
          pinned: true,
          delegate: CollapsingHeroDelegate(
            height: heroHeight,
            child: HeroCarousel(
              manga: _manga.take(min(6, _manga.length)).toList(),
              onTap: _openDetail,
            ),
          ),
        ),
        if (columns <= 1)
          SliverList.separated(
            itemCount: _manga.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, indent: AppSpace.page),
            itemBuilder: (context, i) => _tile(i),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.all(AppSpace.loose),
            sliver: SliverGrid(
              // 0.58: bìa 3/4 chiếm 1/0.75 ≈ 1.333 chiều rộng, phần chữ còn lại
              // ≈ 1/0.58 − 1.333 ≈ 0.39 chiều rộng (~110px ở ô hẹp nhất) — đủ
              // cho title bật 2 dòng + dòng chương + một meta dưới bìa, không
              // ép chữ. (Cũ hơn 0.52: phần chữ thừa chỗ, Spacer() đẩy chữ rơi
              // xuống đáy tạo khoảng trống lơ lửng.)
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                childAspectRatio: 0.58,
                mainAxisSpacing: AppSpace.loose,
                crossAxisSpacing: AppSpace.loose,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) => _cell(i),
                childCount: _manga.length,
              ),
            ),
          ),
        SliverToBoxAdapter(child: _footer()),
      ],
    );
  }

  Widget _cell(int i) {
    final m = _manga[i];
    return MangaPosterCard(manga: m, onTap: () => _openDetail(m));
  }

  Widget _tile(int i) {
    final m = _manga[i];
    return MangaTile(manga: m, onTap: () => _openDetail(m));
  }

  Widget _footer() {
    if (_error != null) {
      return LoadMoreFooter.error(message: _error!, onRetry: _fetch);
    }
    return LoadMoreFooter(loading: _loadingMore, hasMore: _hasMore);
  }

  void _openDetail(Manga m) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailPage(api: widget.api, mangaId: m.id),
      ),
    );
  }
}

/// Badge trạng thái nguồn trên Home (mirror `home_feed_view.dart` của chu):
/// chỉ hiện khi nguồn đang chọn có vẻ lỗi (các request gần đây không với tới
/// host). Bấm để thử lại feed. Khoẻ mạnh thì không chiếm chỗ.
class _SourceHealthBadge extends StatelessWidget {
  final MangaApi api;
  final VoidCallback onRetry;
  const _SourceHealthBadge({required this.api, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: api.sourceHealthy,
      builder: (context, healthy, _) {
        if (healthy) return const SizedBox.shrink();
        return IconButton(
          key: const ValueKey('source-health-badge'),
          tooltip:
              'Nguồn "${api.source.label}" có vẻ đang lỗi — bấm để thử lại',
          onPressed: onRetry,
          icon: Icon(Icons.cloud_off_outlined, color: context.palette.warn),
        );
      },
    );
  }
}

import 'dart:math' show min;

import 'package:flutter/material.dart';

import '../models/api_types.dart';
import '../models/manga.dart';
import '../services/aggregate/active_sources.dart';
import '../services/aggregate/aggregated_manga.dart';
import '../services/aggregate/multi_source_feed.dart';
import '../services/feed_cache.dart';
import '../services/manga_api.dart';
import '../services/source/manga_source.dart';
import '../services/storage/view_mode.dart';
import '../theme/tokens.dart';
import '../utils/cover_prefetch.dart';
import '../utils/responsive.dart';
import '../widgets/collapsing_hero.dart';
import '../widgets/hero_carousel.dart';
import '../widgets/load_more_footer.dart';
import '../widgets/manga_card.dart';
import '../widgets/manga_tile.dart';
import '../widgets/skeleton.dart';
import '../widgets/status_views.dart';
import '../widgets/view_mode_button.dart';
import 'detail_page.dart';
import 'home/home_filters.dart';
import 'search_page.dart';

class HomePage extends StatefulWidget {
  final MangaApi api;
  const HomePage({super.key, required this.api});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ScrollController _scroll = ScrollController();

  /// Các nguồn tham gia lượt gom. Không phải `final`: khung app giữ trang chủ
  /// sống trong `IndexedStack`, nên bật/tắt nguồn ở tab Nguồn **không** dựng
  /// lại màn này — phải tự nghe [ActiveSources] mà dựng lại lượt gom.
  late List<MangaSource> _sources = ActiveSources.instance.list;
  late AggregatedManga _aggregated = _buildAggregated();
  late MultiSourceFeed _feed = _aggregated.listing(_filter);

  AggregatedManga _buildAggregated() => AggregatedManga(
    api: widget.api,
    sources: _sources,
    // Nguồn đang chọn giờ chỉ còn một việc: làm bản đại diện khi một truyện có
    // mặt ở nhiều nguồn.
    preferred: widget.api.source,
  );

  /// Khoá cache phụ thuộc tập nguồn đang bật — tắt một nguồn là trang chủ khác
  /// hẳn, không được lấy lại bản chụp của tập nguồn cũ.
  String get _scope => FeedCache.scopeKey([for (final s in _sources) s.id]);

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
    // Nguồn ĐANG CHỌN đổi -> chỉ đổi bản đại diện của thẻ gộp, nhưng vẫn phải
    // dựng lại lượt gom cho thẻ hiện đúng nguồn ưu tiên mới.
    widget.api.sourceListenable.addListener(_onSourcesChanged);
    // Bật/tắt nguồn -> đổi hẳn phạm vi gom.
    ActiveSources.instance.addListener(_onSourcesChanged);
    // Đổi lưới/danh sách ở màn Tìm kiếm cũng phải áp vào đây — một lựa chọn
    // dùng chung, không phải mỗi màn một kiểu.
    ViewModeStore.instance.mode.addListener(_onViewModeChanged);
    widget.api.setLang(_filter.lang);
    // Nạp mạng như cũ (nguồn dữ liệu chính) và chạy song song việc đọc cache
    // bền — không await cache trước, không chặn hiển thị (trong test cũng vậy:
    // cache đọc file thật nên không thể chặn luồng init).
    _reload();
    _primeFromCache();
  }

  @override
  void dispose() {
    widget.api.sourceListenable.removeListener(_onSourcesChanged);
    ActiveSources.instance.removeListener(_onSourcesChanged);
    ViewModeStore.instance.mode.removeListener(_onViewModeChanged);
    _scroll.dispose();
    super.dispose();
  }

  void _onViewModeChanged() {
    if (mounted) setState(() {});
  }

  /// Tập nguồn (hoặc nguồn ưu tiên) vừa đổi: dựng lại lượt gom rồi tải từ đầu.
  void _onSourcesChanged() {
    if (!mounted) return;
    setState(() {
      _sources = ActiveSources.instance.list;
      _aggregated = _buildAggregated();
      _feed = _aggregated.listing(_filter);
    });
    _reload();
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
    final cached = await widget.api.fetchMangaFromCache(_filter, scope: _scope);
    if (!mounted || cached == null || !cached.canRender) return;
    // Mạng đã có dữ liệu rồi — cache không đáng xen (tránh flash lưới).
    if (_manga.isNotEmpty) return;
    setState(() {
      _page = 0;
      _manga.addAll(cached.stories);
      _hasMore = true;
      _error = null;
    });
    // Bộ gom chưa hề phát những truyện này (chúng đến từ cache đĩa) — báo cho
    // nó biết, không thì cuộn xuống là gặp lại đúng danh sách đang hiện.
    _feed.skip(cached.stories);
    prefetchCovers(cached.stories, count: 6);
    if (cached.shouldRefresh(DateTime.now())) _fetchSilent();
  }

  /// Refresh nền trang-1 khi đã render cache cũ — giữ `_manga` đang hiển thị
  /// tới khi dữ liệu mới về, thay hẳn bằng dữ liệu mới để tránh giật.
  Future<void> _fetchSilent() async {
    try {
      _feed.reset();
      final list = await _feed.nextBatch();
      if (!mounted) return;
      setState(() {
        _page = 1;
        _manga
          ..clear()
          ..addAll(list);
        _hasMore = list.isNotEmpty;
        _error = null;
      });
      widget.api.writeFeedCache(_filter, list, scope: _scope);
      prefetchCovers(list, count: 6);
    } catch (_) {
      // Giữ cache đang hiển thị — refresh nền không được đánh sập feed.
    }
  }

  /// Kéo-để-làm-mới. Khác [_reload] ở chỗ **không xoá danh sách trước**: kéo
  /// xuống mà lưới trắng xoá rồi mới có lại là cảm giác mất dữ liệu. Giữ nội
  /// dung cũ, thay một lượt khi trang mới về; hỏng thì báo bằng SnackBar và để
  /// nguyên thứ đang đọc dở.
  Future<void> _refresh() async {
    if (_manga.isEmpty) return _reload();
    final messenger = ScaffoldMessenger.of(context);
    try {
      _feed.reset();
      final list = await _feed.nextBatch();
      if (!mounted) return;
      setState(() {
        _page = 1;
        _manga
          ..clear()
          ..addAll(list);
        _hasMore = list.isNotEmpty;
        _error = null;
      });
      widget.api.writeFeedCache(_filter, list, scope: _scope);
      prefetchCovers(list, count: 6);
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Không làm mới được: $e'),
          action: SnackBarAction(label: 'Thử lại', onPressed: _refresh),
        ),
      );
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
      // Bộ gom giữ con trỏ trang riêng cho từng nguồn; `reset` là tín hiệu
      // "bắt đầu lại", còn lại chỉ việc xin lượt kế tiếp.
      if (reset) _feed.reset();
      final list = await _feed.nextBatch();
      if (!mounted) return;
      setState(() {
        _page = next;
        _manga.addAll(list);
        // Bộ gom chỉ trả rỗng khi đã vét sạch mọi nguồn, nên không cần đoán
        // theo độ dài trang như hồi một nguồn.
        _hasMore = list.isNotEmpty;
        _loading = false;
        _loadingMore = false;
      });
      // Bơm bìa trang vừa về vào cache ảnh trước khi lưới cuộn tới — giảm
      // nháy placeholder khi cuộn nhanh. Trang 1 cũng là bản snapshot cho cache
      // bền (mở lại app lần sau render ngay).
      prefetchCovers(list, count: 6);
      if (next == 1) widget.api.writeFeedCache(_filter, list, scope: _scope);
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
    setState(() {
      _filter = f;
      // Bộ lọc mới = lượt gom mới: con trỏ trang của từng nguồn, đệm và bộ nhớ
      // "đã phát truyện nào" đều thuộc về bộ lọc cũ. Nguồn không hiểu bộ lọc
      // mới cũng phải được tính lại từ đầu.
      _feed = _aggregated.listing(f);
    });
    _reload();
  }

  Widget _buildSearch(BuildContext context) {
    final gutter = _gutter(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 0, gutter, AppSpace.normal),
      // Ô nhập "giả" chỉ để bấm mở màn Tìm kiếm thật (`SearchPage`).
      child: Semantics(
        button: true,
        label: 'Tìm truyện',
        excludeSemantics: true,
        child: TextField(
          readOnly: true,
          onTap: _openSearch,
          decoration: const InputDecoration(
            hintText: 'Tìm truyện…',
            prefixIcon: Icon(Icons.search),
          ),
        ),
      ),
    );
  }

  Widget _buildFilters(BuildContext context) {
    return HomeFilters(
      api: widget.api,
      filter: _filter,
      onUpdateFilter: _updateFilter,
    );
  }

  /// Lề ngang: desktop thoáng, điện thoại sát mép hơn để bìa còn chỗ thở.
  double _gutter(BuildContext context) =>
      Breakpoints.isWide(context) ? AppSpace.page : AppSpace.loose;

  @override
  Widget build(BuildContext context) {
    final gutter = _gutter(context);
    return SafeArea(
      // Trên màn siêu rộng, để lưới trải hết bề ngang thì bìa phình to còn mắt
      // phải quét cả gang tay mỗi hàng. 1500 vẫn đủ cho 6 cột bìa.
      child: ContentWidth(
        maxWidth: 1500,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                gutter,
                AppSpace.loose,
                gutter,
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
                  const ViewModeButton(),
                  IconButton(
                    tooltip: 'Làm mới',
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
            ),
            _buildSearch(context),
            _buildFilters(context),
            const Divider(height: 1),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  /// Có chiều lọc nào lệch mặc định không — dùng cho màn rỗng (cho nút xoá lọc).
  bool get _filterActive =>
      _filter.sort != MangaSort.latestUpdated ||
      _filter.status != MangaStatus.all ||
      _filter.lang != MangaLang.vi;

  void _resetFilters() => _updateFilter(const MangaFilter());

  Widget _buildBody() {
    // Bề rộng **nội dung**: lưới nằm trong ContentWidth 1500px, đo theo màn
    // 2560px là chia 6 cột vào chỗ chỉ vừa 5.
    final width = MediaQuery.sizeOf(context).width.clamp(0.0, 1500.0);
    final listMode = ViewModeStore.instance.mode.value == MangaViewMode.list;
    // Dưới 380px (cửa sổ chia đôi) lưới 2 cột không còn đọc được tên truyện —
    // rơi về danh sách bất kể người dùng chọn gì.
    final columns = listMode ? 1 : Breakpoints.coverColumns(width);
    if (_loading && _manga.isEmpty) return HomeSkeleton(columns: columns);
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
    // Cao đúng một hero (xem _HeroCarousel build): 8 + 176 (PageView) + 8 + 6
    // (hàng chấm) + 2 dự phòng.
    const heroHeight = 200.0;
    return RefreshIndicator(
      // Kéo-để-làm-mới là cử chỉ mặc định trên điện thoại; thiếu nó người dùng
      // phải thoát tab rồi vào lại mới thấy chương mới.
      onRefresh: _refresh,
      child: CustomScrollView(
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
                  childAspectRatio: Breakpoints.coverAspectRatio(columns),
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
      ),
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

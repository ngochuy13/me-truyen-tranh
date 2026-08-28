import 'dart:math' show min;

import 'package:flutter/material.dart';

import '../models/api_types.dart';
import '../models/manga.dart';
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
import '../widgets/pill_choice.dart';
import '../widgets/skeleton.dart';
import '../widgets/status_views.dart';
import '../widgets/view_mode_button.dart';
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
    widget.api.sourceListenable.removeListener(_reload);
    ViewModeStore.instance.mode.removeListener(_onViewModeChanged);
    _scroll.dispose();
    super.dispose();
  }

  void _onViewModeChanged() {
    if (mounted) setState(() {});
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

  /// Kéo-để-làm-mới. Khác [_reload] ở chỗ **không xoá danh sách trước**: kéo
  /// xuống mà lưới trắng xoá rồi mới có lại là cảm giác mất dữ liệu. Giữ nội
  /// dung cũ, thay một lượt khi trang mới về; hỏng thì báo bằng SnackBar và để
  /// nguyên thứ đang đọc dở.
  Future<void> _refresh() async {
    if (_manga.isEmpty) return _reload();
    final messenger = ScaffoldMessenger.of(context);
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

  /// Thanh lọc: hai dải pill cùng chiều cao, **cuộn ngang** thay vì xuống dòng.
  ///
  /// `Wrap` cũ trên điện thoại đẩy bộ lọc thành ba hàng, ăn gần nửa màn trước
  /// khi thấy được truyện nào. Cuộn ngang giữ chiều cao cố định ở mọi bề rộng.
  Widget _buildFilters(BuildContext context) {
    final gutter = _gutter(context);
    final pad = EdgeInsets.symmetric(horizontal: gutter);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PillBar(
          padding: pad,
          children: [
            _sourceMenu(context),
            _sortMenu(context),
            _langMenu(context),
          ],
        ),
        const SizedBox(height: AppSpace.tight),
        PillBar(
          padding: pad,
          children: [
            for (final s in MangaStatus.values)
              PillChoice(
                label: s.label,
                selected: _filter.status == s,
                onTap: _filter.status == s
                    ? null
                    : () => _updateFilter(_filter.copyWith(status: s)),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.normal),
      ],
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
      active: _filter.sort != const MangaFilter().sort,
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

  Widget _langMenu(BuildContext context) {
    return FilterMenu(
      icon: Icons.language,
      label: _filter.lang.label,
      active: _filter.lang != const MangaFilter().lang,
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
      // Rỗng vì lọc chặt thì phải có nút gỡ lọc ngay tại đây — bắt người dùng
      // mò ngược lên thanh lọc để đoán mình đã chọn gì là thừa một bước.
      const def = MangaFilter();
      final filtered =
          _filter.status != def.status ||
          _filter.sort != def.sort ||
          _filter.lang != def.lang;
      return EmptyView(
        icon: Icons.filter_alt_off_outlined,
        message: 'Không có truyện nào khớp bộ lọc.',
        hint: filtered
            ? 'Thử bỏ bớt bộ lọc, hoặc đổi nguồn ở nút hình quả địa cầu.'
            : 'Nguồn này chưa trả về truyện nào. Thử đổi nguồn hoặc tải lại.',
        action: filtered
            ? FilledButton.tonalIcon(
                onPressed: () => _updateFilter(def),
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('Đặt lại bộ lọc'),
              )
            : FilledButton.tonalIcon(
                onPressed: _reload,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Tải lại'),
              ),
      );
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

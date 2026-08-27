import 'package:flutter/material.dart';

import '../models/api_types.dart';
import '../models/manga.dart';
import '../services/manga_api.dart';
import '../services/source/manga_source.dart';
import '../theme/tokens.dart';
import '../utils/responsive.dart';
import '../widgets/load_more_footer.dart';
import '../widgets/manga_card.dart';
import '../widgets/manga_tile.dart';
import '../widgets/status_views.dart';
import 'detail_page.dart';

enum _SearchState { idle, searching }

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

  String _keyword = '';
  _SearchState _search = _SearchState.idle;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    // Nguồn đổi ở BẤT KỲ đâu (menu ở đây, hay màn Plugin) đều phải nạp lại —
    // nghe ở một chỗ thay vì bắt từng call site nhớ gọi `_reload`.
    widget.api.sourceListenable.addListener(_reload);
    widget.api.setLang(_filter.lang);
    _reload();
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
      final list = _search == _SearchState.searching
          ? await widget.api.searchManga(_keyword, page: next)
          : await widget.api.fetchManga(_filter, page: next);
      if (!mounted) return;
      setState(() {
        _page = next;
        _manga.addAll(list);
        _hasMore = list.length >= _pageSize;
        _loading = false;
        _loadingMore = false;
      });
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

  void _onSearch(String value) {
    final kw = value.trim();
    setState(() {
      _keyword = kw;
      _search = kw.isEmpty ? _SearchState.idle : _SearchState.searching;
    });
    _reload();
  }

  void _updateFilter(MangaFilter f) {
    // Ngôn ngữ lọc phải xuống tới backend, nếu không màn chi tiết vẫn kéo
    // chương theo ngôn ngữ cũ và hiện "chưa có chương nào".
    if (f.lang != _filter.lang) widget.api.setLang(f.lang);
    setState(() => _filter = f);
    _reload();
  }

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
            child: Text(
              'Truyện mới',
              style: Theme.of(context).textTheme.headlineSmall,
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
      child: TextField(
        textInputAction: TextInputAction.search,
        onSubmitted: _onSearch,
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
        ],
      ),
    );
  }

  Widget _sourceMenu(BuildContext context) {
    return ValueListenableBuilder<MangaSource>(
      valueListenable: widget.api.sourceListenable,
      builder: (context, current, _) => _FilterMenu(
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
                  _menuRow(label: s.label, selected: current == s),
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
    return _FilterMenu(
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
            child: _menuRow(label: s.label, selected: _filter.sort == s),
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
    return _FilterMenu(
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
            child: _menuRow(label: l.label, selected: _filter.lang == l),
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
      return EmptyView.noMatches(
        hint: _search == _SearchState.searching
            ? 'Không tìm thấy truyện cho từ khoá "$_keyword".'
            : 'Thử đổi bộ lọc hoặc ngôn ngữ.',
      );
    }
    final columns = Breakpoints.storyColumns(MediaQuery.sizeOf(context).width);
    return CustomScrollView(
      controller: _scroll,
      slivers: [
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

/// Nút menu lọc dạng chip: mở [PopupMenuButton], hiện check bên cạnh mục chọn.
class _FilterMenu extends StatelessWidget {
  final IconData icon;
  final String label;
  final ValueChanged<Object?> onSelected;
  final List<PopupMenuEntry<Object?>> items;

  const _FilterMenu({
    required this.icon,
    required this.label,
    required this.onSelected,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return PopupMenuButton<Object?>(
      onSelected: onSelected,
      itemBuilder: (_) => items,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: p.cardBg,
          borderRadius: BorderRadius.circular(AppControl.pillRadius),
          border: Border.all(color: p.divider),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: p.textSecondary),
            const SizedBox(width: 6),
            Text(label, style: theme.textTheme.labelMedium),
            Icon(Icons.arrow_drop_down, size: 18, color: p.textFaint),
          ],
        ),
      ),
    );
  }
}

Widget _menuRow({required String label, required bool selected}) {
  return Row(
    children: [
      Icon(selected ? Icons.check : Icons.radio_button_unchecked, size: 16),
      const SizedBox(width: 8),
      Text(label),
    ],
  );
}

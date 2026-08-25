import 'package:flutter/material.dart';

import '../models/api_types.dart';
import '../models/manga.dart';
import '../services/manga_api.dart';
import '../theme/tokens.dart';
import '../widgets/load_more_footer.dart';
import '../widgets/manga_cover.dart';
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
  bool _loadMore = false;
  bool _hasMore = true;
  String? _error;

  String _keyword = '';
  _SearchState _search = _SearchState.idle;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _reload();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >=
        _scroll.position.maxScrollExtent - 400) {
      _loadMore();
    }
  }

  Future<void> _reload() async {
    setState(() {
      _page = 0;
      _manga.clear();
      _hasMore = true;
      _error = null;
      _loading = true;
    });
    await _fetch(reset: true);
  }

  Future<void> _loadMore() async {
    if (_loading || _loadMore || !_hasMore) return;
    await _fetch();
  }

  Future<void> _fetch({bool reset = false}) async {
    if (reset) {
      setState(() => _loading = true);
    } else {
      setState(() => _loadMore = true);
    }
    try {
      final next = _page + 1;
      final list = _search == _SearchState.searching
          ? await widget.api.searchManga(_keyword, page: next)
          : await widget.api.fetchManga(_filter, page: next);
      if (!mounted) return;
      setState(() {
        _page = next;
        _manga.addAll(list);
        _hasMore = list.length >= 20;
        _loading = false;
        _loadMore = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadMore = false;
        _error = e.toString();
      });
    }
  }

  void _onSearch(String value) {
    final kw = value.trim();
    setState(() {
      _keyword = kw;
      _search = kw.isEmpty ? _SearchState.idle : _SearchState.searching;
    });
    _reload();
  }

  void _updateFilter(MangaFilter f) {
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
            child: Text('Truyện mới',
                style: Theme.of(context).textTheme.headlineSmall),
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
        AppSpace.page, 0, AppSpace.page, AppSpace.normal),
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
        AppSpace.page, 0, AppSpace.page, AppSpace.normal),
      child: Wrap(
        spacing: AppSpace.tight,
        runSpacing: AppSpace.tight,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _sortMenu(context),
          _statusMenu(context),
          _langMenu(context),
        ],
      ),
    );
  }

  Widget _sortMenu(BuildContext context) {
    final p = context.palette;
    return MenuAnchor(
      builder: (context, controller, _) => OutlinedButton.icon(
        onPressed: () => controller.isOpen
            ? controller.close()
            : controller.open(),
        icon: const Icon(Icons.swap_vert, size: 16),
        label: Text(_filter.sort.label),
      ),
      menuChildren: [
        for (final s in MangaSort.values)
          CheckedPopupMenuItem(
            checked: _filter.sort == s,
            value: s,
            child: Text(s.label),
          ),
      ],
      onSelected: (v) {
        final s = v as MangaSort;
        if (s != _filter.sort) _updateFilter(_filter.copyWith(sort: s));
      },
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
    return MenuAnchor(
      builder: (context, controller, _) => OutlinedButton.icon(
        onPressed: () => controller.isOpen
            ? controller.close()
            : controller.open(),
        icon: const Icon(Icons.language, size: 16),
        label: Text(_filter.lang.label),
      ),
      menuChildren: [
        for (final l in MangaLang.values)
          CheckedPopupMenuItem(
            checked: _filter.lang == l,
            value: l,
            child: Text(l.label),
          ),
      ],
      onSelected: (v) {
        final l = v as MangaLang;
        if (l != _filter.lang) _updateFilter(_filter.copyWith(lang: l));
      },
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
    return ListView.separated(
      controller: _scroll,
      itemCount: _manga.length + 1,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: AppSpace.page),
      itemBuilder: (context, i) {
        if (i == _manga.length) {
          return _hasMore
              ? const LoadMoreFooter(loading: true)
              : const LoadMoreFooter();
        }
        final m = _manga[i];
        return MangaTile(
          manga: m,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => DetailPage(api: widget.api, mangaId: m.id),
            ),
          ),
        );
      },
    );
  }
}

import 'dart:math' show min;

import 'package:flutter/material.dart';

import '../models/api_types.dart';
import '../models/manga.dart';
import '../services/manga_api.dart';
import '../theme/tokens.dart';
import '../utils/responsive.dart';
import '../widgets/manga_card.dart';
import '../widgets/skeleton.dart';
import '../widgets/status_views.dart';
import 'detail_page.dart';

/// Màn "Truyện cùng thể loại" — mở khi chạm vào một chip thể loại trên màn
/// chi tiết. Liệt kê các truyện khác cùng chứa thể loại đó.
///
/// Không có API lọc theo thể loại (MangaDex vứt tag ID, chỉ giữ tên bản địa
/// hoá của từng nguồn), nên `GenrePage` nạp một lần phần đầu của feed bằng
/// `fetchManga` rồi lọc theo thể loại **trong bộ nhớ** — chạy đúng trên mọi
/// nguồn bất kể nguồn đó có backend hỗ trợ lọc thể loại hay không.
class GenrePage extends StatefulWidget {
  final MangaApi api;
  final String genre;
  const GenrePage({super.key, required this.api, required this.genre});

  @override
  State<GenrePage> createState() => _GenrePageState();
}

class _GenrePageState extends State<GenrePage> {
  List<Manga>? _manga;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Lấy môt bó thật dài của feed (bớt lệ thuộc vào việc truyện cùng thể
      // loại có nằm đủ nông không), rồi lọc theo thể loại khớp một phần.
      final q = widget.genre.trim().toLowerCase();
      final all = <Manga>[];
      var page = 1;
      const maxPages = 4;
      while (page <= maxPages) {
        final batch = await widget.api.fetchManga(
          MangaFilter(lang: MangaLang.vi),
          page: page,
        );
        if (batch.isEmpty) break;
        all.addAll(batch.where((m) =>
            m.id != '' &&
            m.genres.any((g) => g.toLowerCase().contains(q))));
        page += 1;
      }
      if (!mounted) return;
      setState(() {
        _manga = all;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  void _openDetail(Manga m) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailPage(api: widget.api, mangaId: m.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.genre)),
      body: _body(),
    );
  }

  Widget _body() {
    if (_loading) return _grid(_manga ?? const [], loading: true);
    if (_error != null) {
      return ErrorView(message: _error!, onRetry: _load);
    }
    final list = _manga ?? const [];
    if (list.isEmpty) {
      return EmptyView(
        icon: Icons.local_offer_outlined,
        message: 'Chưa có truyện cùng thể loại "${widget.genre}".',
        hint: 'Thử một thể loại khác trên màn chi tiết.',
      );
    }
    return _grid(list);
  }

  /// Lưới bìa giống Home: nhiều cột trên desktop, 2 cột trên điện thoại — cùng
  /// một ngôn ngữ thị giác để không đánh tráo trải nghiệm đang quen.
  Widget _grid(List<Manga> list, {bool loading = false}) {
    final width = MediaQuery.sizeOf(context).width.clamp(0.0, 1500.0);
    final columns = Breakpoints.coverColumns(width);
    final show = loading ? List.filled(8, null) : list;
    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        slivers: [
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
                (context, i) {
                  final m = show[i];
                  if (m == null) return const _CellSkeleton();
                  return MangaPosterCard(manga: m, onTap: () => _openDetail(m));
                },
                childCount: min(show.length, columns * 4),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.loose),
              child: Text(
                '${list.length} truyện cùng thể loại "${widget.genre}"',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Khung dáng một ô bìa đang tải — giống HomeSkeleton nhưng cho một ô duy nhất.
class _CellSkeleton extends StatelessWidget {
  const _CellSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: SkeletonBox(borderRadius: BorderRadius.circular(8))),
        const SizedBox(height: 6),
        const SkeletonBox(height: 12),
        const SizedBox(height: 4),
        const SkeletonBox(height: 10, width: 60),
      ],
    );
  }
}

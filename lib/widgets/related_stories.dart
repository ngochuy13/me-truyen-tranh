import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../services/source/image_headers.dart';
import '../theme/tokens.dart';
import 'manga_cover_cell.dart';

/// Dòng "Cùng tác giả" — hàng ngang các truyện khác của cùng tác giả, tự nạp
/// khi vào màn. Là dòng phụ nên **không bao giờ làm sập màn chi tiết**: không
/// có dữ liệu hay lỗi (kể cả nguồn không hỗ trợ — `UnsupportedError`) thì tự
/// ẩn trả về `SizedBox.shrink()`.
class RelatedStories extends StatefulWidget {
  final String title;
  final Future<List<Manga>> Function() load;
  final String? excludeId;
  final ValueChanged<Manga> onTap;

  const RelatedStories({
    super.key,
    required this.title,
    required this.load,
    this.excludeId,
    required this.onTap,
  });

  @override
  State<RelatedStories> createState() => _RelatedStoriesState();
}

class _RelatedStoriesState extends State<RelatedStories> {
  List<Manga> _items = const [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await widget.load();
      final exclude = widget.excludeId;
      final filtered = exclude == null
          ? list
          : list.where((m) => m.id != exclude).toList();
      if (!mounted) return;
      setState(() {
        _items = filtered;
        _loaded = true;
      });
      // Giữ ảnh bìa nóng sẵn để khi người dùng cuộn ngang hàng này không bị
      // giật placeholder. Lỗi tải bìa riêng từng ảnh là chuyện của MangaCover.
      for (final m in filtered) {
        final url = m.coverUrl;
        if (url == null || url.isEmpty) continue;
        precacheImage(
          CachedNetworkImageProvider(url, headers: _refererHeaders()),
          context,
        );
      }
    } catch (_) {
      // Dòng phụ không đáng chặn trang: lỗi (mạng, nguồn chưa hỗ trợ …) thì ẩn
      // hẳn — lỗi thì cũng chẳng có dữ liệu nào để hiển thị.
      if (!mounted) return;
      setState(() {
        _items = const [];
        _loaded = true;
      });
    }
  }

  Map<String, String>? _refererHeaders() {
    final r = ImageHeaders.instance.referer.value;
    return r == null ? null : {'Referer': r};
  }

  @override
  Widget build(BuildContext context) {
    // Chưa xong hay rỗng → không để lại chỗ nào trống, dòng biến mất hẳn.
    if (!_loaded || _items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.page,
            AppSpace.section,
            AppSpace.page,
            AppSpace.tight,
          ),
          child: Text(widget.title, style: theme.textTheme.titleMedium),
        ),
        SizedBox(
          height: 200,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
            itemCount: _items.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpace.loose),
            itemBuilder: (context, i) {
              final m = _items[i];
              return SizedBox(
                width: AppControl.coverWidth,
                child: MangaCoverCell(manga: m, onTap: () => widget.onTap(m)),
              );
            },
          ),
        ),
      ],
    );
  }
}

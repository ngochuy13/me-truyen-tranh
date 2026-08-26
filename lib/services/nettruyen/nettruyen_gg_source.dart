import 'package:html/dom.dart' as dom;

import 'nettruyen_base.dart';
import 'nettruyen_parse.dart';

/// Nguồn NetTruyenGG (`nettruyen.gg`) — engine NetTruyen, biến thể đơn giản:
/// id truyện chính là slug nên API chương không cần gì thêm.
class NetTruyenGgBackend extends NetTruyenBase {
  NetTruyenGgBackend({super.client});

  @override
  String get origin => 'https://nettruyen.gg';

  /// `/` là landing SEO + farm link cá cược, **0 link truyện** — danh sách
  /// thật nằm ở `/trang-chu`.
  @override
  String get listPath => '/trang-chu';

  /// Detail path là `/truyen-tranh/{slug}` (không hậu tố id) nên id truyện đã
  /// đúng là slug API cần.
  @override
  NetTruyenComic comicRef(String id, dom.Document detail) => NetTruyenComic(
    slug: id,
    apiQuery: 'slug=${Uri.encodeQueryComponent(id)}',
  );

  /// Dựng URL bằng `chuong-{chapter_num}`, **không** dùng `chapter_slug`: API
  /// trả trường đó không nhất quán (`chapter-1295` cho chương mới, `chuong-1`
  /// cho chương cũ), còn site nhận `chuong-{num}` cho cả hai.
  @override
  String chapterRef(NetTruyenComic comic, Map<String, dynamic> item) =>
      '${comic.slug}/chuong-${numText(item['chapter_num'])}';
}

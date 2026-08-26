import 'package:html/dom.dart' as dom;

import '../../models/api_types.dart';
import 'nettruyen_base.dart';
import 'nettruyen_parse.dart';

/// Nguồn NetTruyenAR (`nettruyenar.com`) — engine NetTruyen, biến thể có
/// `comicId`: detail path là `/truyen-tranh/{slug}-{comicId}` và API chương
/// bắt buộc cả hai tham số.
class NetTruyenArBackend extends NetTruyenBase {
  NetTruyenArBackend({super.client});

  @override
  String get origin => 'https://nettruyenar.com';

  @override
  String get listPath => '/';

  /// Trang chi tiết nhúng `gOpts.comicSlug = '…'` và `gOpts.comicId = '1099'`.
  static final RegExp _slugRe = RegExp('comicSlug\\s*[:=]\\s*[\'"]([^\'"]+)');
  static final RegExp _idRe = RegExp('comicId\\s*[:=]\\s*[\'"]?(\\d+)');

  /// Thiếu `comicId` thì API trả **302** chứ không phải JSON, và nếu cứ gọi
  /// thì danh sách chương lặng lẽ rơi xuống DOM 20 mục. Ném ở đây để hỏng
  /// thành tiếng thay vì thành một truyện 1325 chương hiện 20.
  @override
  NetTruyenComic comicRef(String id, dom.Document detail) {
    final scripts = detail.querySelectorAll('script').map((s) => s.text).join();
    final comicId = _idRe.firstMatch(scripts)?.group(1);
    if (comicId == null) {
      throw ApiException(
        'Không đọc được comicId của "$id" trên $origin — API chương thiếu '
        'tham số này sẽ trả 302 thay vì JSON.',
      );
    }
    final slug = _slugRe.firstMatch(scripts)?.group(1) ?? id;
    return NetTruyenComic(
      slug: slug,
      apiQuery: 'slug=${Uri.encodeQueryComponent(slug)}&comicId=$comicId',
    );
  }

  @override
  String chapterRef(NetTruyenComic comic, Map<String, dynamic> item) =>
      '${comic.slug}/chapter-${numText(item['chapter_num'])}'
      '/${item['chapter_id']}';
}

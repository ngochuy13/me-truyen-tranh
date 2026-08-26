import 'package:html/dom.dart' as dom;

import '../../models/chapter.dart';
import '../../models/manga.dart';

/// Đọc DOM của engine NetTruyen. Tách khỏi `nettruyen_base.dart` để phần
/// selector — thứ vỡ mỗi lần site đổi giao diện — nằm gọn một chỗ, không lẫn
/// với HTTP và luồng gọi.
///
/// Hai nguồn `nettruyengg`/`nettruyenar` dùng chung toàn bộ file này; khác
/// nhau chỉ ở [origin] để nối URL tương đối.
class NetTruyenParser {
  const NetTruyenParser(this.origin);

  /// Origin của nguồn, **không** có dấu `/` cuối.
  final String origin;

  /// Ảnh trang đọc nằm trong `.reading-detail` dưới dạng lazy-load
  /// (`data-src`).
  ///
  /// KHÔNG đổi về `div.page-chapter img` như bản Electron cũ: selector đó
  /// không còn tồn tại, và hồi đó nó rơi xuống fallback JSON-LD chỉ có 3 URL
  /// nên chương 19 trang tải đúng 3 trang mà không báo lỗi gì.
  static const String pageImageSelector = '.reading-detail img';

  // ------------------------------------------------------------- Danh sách

  List<Manga> mangaItems(dom.Document doc) => doc
      .querySelectorAll('div.items div.row div.item')
      .map(_mangaFromItem)
      .where((m) => m.id.isNotEmpty)
      .toList();

  Manga _mangaFromItem(dom.Element item) {
    final link = item.querySelector('figcaption h3 a');
    return Manga(
      id: refFromHref(link?.attributes['href'] ?? ''),
      title: (link?.attributes['title'] ?? link?.text ?? '').trim(),
      coverUrl: resolve(
        _thumbUrl(item.querySelector('.image a img.image-thumb')),
      ),
      latestChapter: _textOf(item.querySelector('ul.comic-item li.chapter a')),
    );
  }

  // -------------------------------------------------------------- Chi tiết

  Manga mangaDetail(String id, dom.Document doc) => Manga(
    id: id,
    title: _textOf(doc.querySelector('h1.title-detail')) ?? id,
    coverUrl: resolve(
      _thumbUrl(doc.querySelector('.detail-info .col-image img.image-thumb')) ??
          doc.querySelector('meta[property="og:image"]')?.attributes['content'],
    ),
    description: _textOf(doc.querySelector('.detail-content .shortened')) ?? '',
  );

  // ---------------------------------------------------------------- Chương

  /// Chương đọc từ DOM — chỉ là **fallback**: `#nt_listchapter` render tối đa
  /// 20 mục nên đây luôn là danh sách cụt so với API.
  List<Chapter> domChapters(dom.Document doc) =>
      doc.querySelectorAll('#nt_listchapter li.row a[href]').map((a) {
        final text = a.text.trim();
        return Chapter(
          id: refFromHref(a.attributes['href'] ?? ''),
          title: text,
          number: chapterNumber(text),
        );
      }).toList();

  List<String> pageUrls(dom.Document doc) => doc
      .querySelectorAll(pageImageSelector)
      .map((img) => resolve(_pageUrl(img)))
      .whereType<String>()
      .toList();

  // --------------------------------------------------------------- Helpers

  static String? _textOf(dom.Element? el) {
    final t = el?.text.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  static String? _firstAttr(dom.Element? el, List<String> names) {
    if (el == null) return null;
    for (final n in names) {
      final v = el.attributes[n]?.trim();
      if (v != null && v.isNotEmpty) return v;
    }
    return null;
  }

  /// Ảnh bìa: ở trang danh sách `src` chỉ là placeholder `thumb-default.jpg`,
  /// URL thật nằm ở `data-original`; ở trang chi tiết thì `src` mới là thật.
  static String? _thumbUrl(dom.Element? img) =>
      _firstAttr(img, const ['data-original', 'data-src', 'src']);

  /// Ảnh trang đọc: `data-src` là CDN chính, `data-sv1`/`data-sv2` dự phòng.
  static String? _pageUrl(dom.Element? img) =>
      _firstAttr(img, const ['data-src', 'src']);

  /// `https://x/truyen-tranh/abc-1` và `/truyen-tranh/abc-1/chuong-2` →
  /// `abc-1`, `abc-1/chuong-2`.
  static String refFromHref(String href) {
    const marker = '/truyen-tranh/';
    var h = href.trim();
    final i = h.indexOf(marker);
    if (i >= 0) h = h.substring(i + marker.length);
    return h.replaceAll(RegExp(r'^/+|/+$'), '');
  }

  /// "Chương 695" → "695".
  static String? chapterNumber(String text) =>
      RegExp(r'(\d+(?:\.\d+)?)').firstMatch(text.trim())?.group(1);

  String? resolve(String? url) {
    final u = url?.trim();
    if (u == null || u.isEmpty) return null;
    if (u.startsWith('http://') || u.startsWith('https://')) return u;
    if (u.startsWith('//')) return 'https:$u';
    return Uri.parse(origin).resolve(u).toString();
  }
}

/// `1295` / `1295.0` / `"1295"` → `"1295"`. JSON trả số lúc int lúc double, để
/// nguyên thì URL chương thành `chuong-1295.0`.
String numText(Object? v) {
  if (v is num && v == v.roundToDouble()) return v.toInt().toString();
  return '${v ?? ''}'.trim();
}

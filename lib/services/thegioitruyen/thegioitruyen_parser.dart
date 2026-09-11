import 'package:html/dom.dart' as dom;

import '../../models/manga.dart';
import 'thegioitruyen_site.dart';

/// Bóc HTML thô của Thế Giới Truyện ra dữ liệu — thuần, không network.
///
/// Các hàm trả `id` là slug (`/truyen/<slug>/` → `<slug>`; chương
/// `/truyen/<slug>/chap-<n>/` → `<slug>/chap-<n>`). Cover resolve theo [base] là
/// `href` gốc của trang (site dùng 2 host cover khác nhau theo ngữ cảnh, không
/// hardcode host ở đây).
class ThegioitruyenParser {
  /// Bìa: ưu src, fallback data-src (mirror các nguồn scrape khác).
  static String? coverUrl(dom.Element? img) {
    if (img == null) return null;
    for (final attr in const ['src', 'data-src']) {
      final v = img.attributes[attr]?.trim();
      if (v != null && v.isNotEmpty) return v;
    }
    return null;
  }

  static String? resolve(Uri base, String? url) {
    if (url == null || url.isEmpty) return null;
    final u = url.trim();
    if (u.startsWith('http://') || u.startsWith('https://')) return u;
    if (u.startsWith('//')) return '${base.scheme}:$u';
    return base.resolve(u).toString();
  }

  /// `/truyen/abc-def/...` → `abc-def`. Href tuyệt đối thì bóc phần path.
  static String? slugFromHref(String href) {
    final uri = Uri.tryParse(href.trim());
    if (uri == null) return null;
    final segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    // `truyen/<slug>/...` → idx 1 là slug.
    if (segs.length >= 2 && segs[0] == 'truyen') return segs[1];
    return segs.isNotEmpty ? segs.last : null;
  }

  /// Số chương từ id `<slug>/chap-<n>` → `n` (null nếu không đánh số).
  static String? chapterNumber(String chapterId) {
    final m = RegExp(r'/chap-(\d+)').firstMatch(chapterId);
    return m?.group(1);
  }

  // ------------------------------------------------------------- Listing

  /// Một item trên trang archive `/truyen/`.
  static Manga mangaFromCard(
    dom.Element card, {
    String origin = ThegioitruyenSite.origin,
  }) {
    final base = Uri.parse(origin);
    final titleA = card.querySelector(TgtSelectors.cardTitle);
    final href = titleA?.attributes['href'] ?? '';
    return Manga(
      id: slugFromHref(href) ?? '',
      title: titleA?.text.trim() ?? '',
      coverUrl: resolve(
        base,
        coverUrl(card.querySelector(TgtSelectors.cardCover)),
      ),
      latestChapter: card.querySelector(TgtSelectors.cardLatest)?.text.trim(),
    );
  }

  // ------------------------------------------------------------ Detail

  /// Mô tả detail: gom text của `div.tgt-desc`, cắt khoảng trắng thừa.
  static String cleanDescription(String raw) =>
      raw.replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Trạng thái ("Đang phát hành"/"Hoàn thành") từ bảng meta — đọc ô `Tình trạng`.
  /// Row meta là `<th>Nhãn</th><td>Giá trị</td>` nên dò `td` có `th` trước đó.
  static String statusFrom(dom.Document doc) {
    for (final td in doc.querySelectorAll('td')) {
      final th = td.previousElementSibling;
      if (th?.text.trim() == 'Tình trạng') return td.text.trim();
    }
    return '';
  }
}

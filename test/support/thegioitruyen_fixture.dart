import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// HTML mẫu cho nguồn Thế Giới Truyện `thegioitruyen.vn` — cắt theo cấu trúc
/// thật (đã probe 2026-09-11): archive `/truyen/` dùng `div.tgt-grid >
/// div.tgt-card` (title `a.tgt-card-title`, bìa `a.tgt-card-thumb img`, chương
/// mới `span.tgt-card-chap`), search `/?s=` dùng `article.wp-block-post` (title
/// `h2.wp-block-post-title a`, bìa `figure... img`), detail cover
/// `div.tgt-info-thumb img` + mô tả `div.tgt-desc` + chương
/// `a.tgt-chapter-item`, trang đọc ảnh `div.tgt-reader-pages img` (src qua proxy
/// nội bộ HTML-encoded `&#038;`). Không test nào chạm mạng.
///
/// Bẫy cốt lõi: chương liệt kê **mới-trước** (121 → 1) nên phải đảo về cũ → mới;
/// ảnh chương là proxy tương đối (`qq-img-proxy.php?sub=...&host=...&src=...`).

/// Trang archive `/truyen/` — 2 card (có chương mới, bìa đủ src/data-src).
String thegioitruyenListHtml() {
  return '''
<html><body>
  <div class="tgt-grid">
    <div class="tgt-card">
      <a href="https://thegioitruyen.vn/truyen/toi-tro-thanh-me-cua-chien-binh/" class="tgt-card-thumb">
        <img src="https://thegioitruyen.vn/wp-content/uploads/tgt-comics/toi-tro-thanh-me-cua-chien-binh-thumb.webp">
      </a>
      <div class="tgt-card-info">
        <a href="https://thegioitruyen.vn/truyen/toi-tro-thanh-me-cua-chien-binh/" class="tgt-card-title">Tôi Trở Thành Mẹ Của Chiến Binh</a>
        <span class="tgt-card-chap"><span>Chap 121</span><span class="tgt-card-time">10 phút trước</span></span>
      </div>
    </div>
    <div class="tgt-card">
      <a href="https://thegioitruyen.vn/truyen/hero-killer/" class="tgt-card-thumb">
        <img data-src="https://data.thegioitruyen.vn/tgt-comics/hero-killer-thumb.webp">
      </a>
      <div class="tgt-card-info">
        <a href="https://thegioitruyen.vn/truyen/hero-killer/" class="tgt-card-title">Hero Killer</a>
        <span class="tgt-card-chap"><span>Chap 90</span></span>
      </div>
    </div>
  </div>
</body></html>''';
}

/// Kết quả search — WordPress `article.wp-block-post` với `h2.wp-block-post-title a`
/// + bìa `figure.wp-block-post-featured-image img` (host `data.thegioitruyen.vn`).
String thegioitruyenSearchHtml() {
  return '''
<html><body>
  <article class="wp-block-post post-1 truyen type-truyen">
    <figure class="wp-block-post-featured-image">
      <a href="https://thegioitruyen.vn/truyen/cuoi-rong/"><img src="https://data.thegioitruyen.vn/tgt-comics/cuoi-rong-thumb.webp"></a>
    </figure>
    <h2 class="wp-block-post-title"><a href="https://thegioitruyen.vn/truyen/cuoi-rong/">Cưỡi Rồng</a></h2>
  </article>
  <article class="wp-block-post post-2 truyen type-truyen">
    <figure class="wp-block-post-featured-image">
      <a href="https://thegioitruyen.vn/truyen/dau-dung/"><img data-src="https://data.thegioitruyen.vn/tgt-comics/dau-dung-thumb.webp"></a>
    </figure>
    <h2 class="wp-block-post-title"><a href="https://thegioitruyen.vn/truyen/dau-dung/">Đấu Đừng</a></h2>
  </article>
</body></html>''';
}

/// Trang chi tiết — cover `div.tgt-info-thumb img`, mô tả `div.tgt-desc`, meta
/// `Tình trạng`, chương `a.tgt-chapter-item` liệt kê mới-trước (3 → 2 → 1).
String thegioitruyenDetailHtml({
  String slug = 'toi-tro-thanh-me-cua-chien-binh',
}) {
  return '''
<html><body>
  <h1>Tôi Trở Thành Mẹ Của Chiến Binh</h1>
  <div class="tgt-detail-sidebar">
    <div class="tgt-info-thumb">
      <img src="https://thegioitruyen.vn/wp-content/uploads/tgt-comics/$slug-thumb.webp">
    </div>
  </div>
  <div class="tgt-desc"><p>Tôi Trở Thành Mẹ Của Chiến Binh là bộ manhwa lãng mạn.</p></div>
  <table class="tgt-meta-table">
    <tr><th>Tác giả</th><td><a href="/tac-gia/author/">Tác giả X</a></td></tr>
    <tr><th>Tình trạng</th><td>Đang phát hành</td></tr>
  </table>
  <div>
    <a href="https://thegioitruyen.vn/truyen/$slug/chap-3/" class="tgt-chapter-item"><span class="tgt-chap-name">Chapter 3</span></a>
    <a href="https://thegioitruyen.vn/truyen/$slug/chap-2/" class="tgt-chapter-item"><span class="tgt-chap-name">Chapter 2</span></a>
    <a href="https://thegioitruyen.vn/truyen/$slug/chap-1/" class="tgt-chapter-item"><span class="tgt-chap-name">Chapter 1</span></a>
  </div>
</body></html>''';
}

/// Trang đọc — ảnh `div.tgt-reader-pages img`, src là proxy nội bộ HTML-encoded
/// (`&#038;` = `&`); có ảnh mồi ngoài container phải bị bỏ.
String thegioitruyenChapterHtml({
  String slug = 'toi-tro-thanh-me-cua-chien-binh',
}) {
  String proxy(int n) =>
      '/wp-content/plugins/tgt-comic-sync/qq-img-proxy.php?sub=&#038;host=hinhhinh.com&#038;src=12892/$slug/$n.jpg';
  return '''
<html><body>
  <div class="tgt-reader-pages">
    <img src="${proxy(0)}" alt="trang 1">
    <img src="${proxy(1)}" alt="trang 2">
    <img src="${proxy(2)}" alt="trang 3">
  </div>
  <div class="ads"><img src="/wp-content/uploads/decoy/top.jpg"></div>
</body></html>''';
}

/// Router thegioitruyen: ghi lại URL rồi trả HTML theo đường dẫn.
MockClient thegioitruyenClient({required List<Uri> calls}) =>
    MockClient((req) async {
      calls.add(req.url);
      http.Response ok(String body) =>
          http.Response.bytes(utf8.encode(body), 200);
      final path = req.url.path;
      final queryS = req.url.queryParameters['s'];
      if (queryS != null) return ok(thegioitruyenSearchHtml());
      if (path == '/truyen/' || RegExp(r'^/truyen/page/\d+/$').hasMatch(path)) {
        return ok(thegioitruyenListHtml());
      }
      if (RegExp(r'^/truyen/[^/]+/chap-').hasMatch(path)) {
        return ok(thegioitruyenChapterHtml());
      }
      if (RegExp(r'^/truyen/[^/]+/$').hasMatch(path)) {
        return ok(thegioitruyenDetailHtml());
      }
      return ok(thegioitruyenDetailHtml());
    });

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// HTML mẫu cho nguồn ViviComic `vivicomic.com` — cắt theo cấu trúc thật (đã
/// probe 2026-08-26): listing `div.comic-card`, detail `h1.comic-title` +
/// `div.comic-cover-img`, chương `#chapterList a.chapter-item`, ảnh trang
/// `div.reader-content img.reader-img`. Không test nào chạm mạng.
///
/// Bẫy cốt lõi: id chương có **thập phân** (`chap-1.2`, `chap-1.10`) và href
/// chương **không** nằm dưới `/truyen-tranh/` — dùng `/{slug}-chap-{n}`. Bìa chỉ
/// có `data-src` (lazy-load).

/// Trang danh sách — 2 bìa `data-src`, chương mới nhất ở `.chap-link`.
String vivicomicListingHtml() {
  return '''
<html><body>
  <div class="comic-card">
    <a class="comic-card-thumb" href="/truyen-tranh/toi-cuong-hoc-ba">
      <img class="comic-thumb-img" data-src="https://cdn.vivicomic.com/covers/toi-cuong-hoc-ba.jpg">
    </a>
    <div class="comic-card-title"><a href="/truyen-tranh/toi-cuong-hoc-ba">Tôi Cường Học Bá</a></div>
    <a class="chap-link" href="/toi-cuong-hoc-ba-chap-12">Chap 12</a>
  </div>
  <div class="comic-card">
    <a class="comic-card-thumb" href="/truyen-tranh/cau-be-rong">
      <img class="comic-thumb-img" src="https://cdn.vivicomic.com/covers/cau-be-rong.jpg">
    </a>
    <div class="comic-card-title"><a href="/truyen-tranh/cau-be-rong">Cậu Bé Rồng</a></div>
    <a class="chap-link" href="/cau-be-rong-chap-5">Chap 5</a>
  </div>
</body></html>''';
}

/// Trang chi tiết — chương liệt kê mới-trước (12, 1.10, 1.2, 1 → `oldestFirst`).
/// `#chapterList` chứa cả một mục quảng cáo không phải `a.chapter-item`.
String vivicomicDetailHtml({String slug = 'toi-cuong-hoc-ba'}) {
  return '''
<html><body>
  <h1 class="comic-title">Tôi Cường Học Bá</h1>
  <img class="comic-cover-img" data-src="https://cdn.vivicomic.com/covers/$slug.jpg">
  <div itemprop="description"><p>Đọc truyện Tôi Cường Học Bá online.</p></div>
  <div id="chapterList">
    <a class="chapter-item" href="/$slug-chap-12"><span class="chap-name">Chap 12</span></a>
    <a class="chapter-item" href="/$slug-chap-1.10"><span class="chap-name">Chap 1.10</span></a>
    <a class="chapter-item" href="/$slug-chap-1.2"><span class="chap-name">Chap 1.2</span></a>
    <a class="chapter-item" href="/$slug-chap-1"><span class="chap-name">Chap 1</span></a>
    <div class="ads"><a href="/truyen-khac-chap-99">Chap khác</a></div>
  </div>
</body></html>''';
}

/// Trang đọc — 3 ảnh `img.reader-img` trong `div.reader-content`, path giữ số
/// chương thập phân nguyên vẹn (`/1.2/page_N.jpg`).
String vivicomicReaderHtml({
  String slug = 'toi-cuong-hoc-ba',
  String chap = '1.2',
}) {
  return '''
<html><body>
  <div class="reader-content">
    <img class="reader-img" data-src="https://cdn.vivicomic.com/img2/$slug/$chap/page_0.jpg">
    <img class="reader-img" src="https://cdn.vivicomic.com/img2/$slug/$chap/page_1.jpg">
    <img class="reader-img" data-src="https://cdn.vivicomic.com/img2/$slug/$chap/page_2.jpg">
  </div>
  <div class="ads"><img class="reader-img" src="https://cdn.vivicomic.com/decoy.jpg"></div>
</body></html>''';
}

/// Router vivicomic: ghi lại URL rồi trả HTML theo đường dẫn.
MockClient vivicomicClient({required List<Uri> calls}) =>
    MockClient((req) async {
      calls.add(req.url);
      http.Response ok(String body) =>
          http.Response.bytes(utf8.encode(body), 200);
      final path = req.url.path;
      if (path == '/danh-sach-truyen' || path == '/tim-kiem') {
        return ok(vivicomicListingHtml());
      }
      // Chi tiết và trang đọc đều ở path ngang cấp: chứa `-chap-` là trang đọc.
      if (path.contains('-chap-')) {
        return ok(vivicomicReaderHtml());
      }
      return ok(vivicomicDetailHtml());
    });

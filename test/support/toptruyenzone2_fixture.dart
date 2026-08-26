import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// HTML mẫu cho nguồn TopTruyenZone2 `www.toptruyenzone10.com` — cắt theo cấu
/// trúc thật (đã probe 2026-08-26): listing `div.item-manga`, detail
/// `h1.title-manga` + `img.image-comic`, chương `#list-chapter-dt li.row
/// a.chapter` mang `data-chapter` + `data-id`, ảnh trang
/// `div.list-image-detail div.page-chapter img` **protocol-relative**
/// (`//sNN.anhvip.xyz/...`). Không test nào chạm mạng.
///
/// Bẫy cốt lõi: `li.row[style="display:none"]` nhồi 1 link chương **sang truyện
/// khác** (data-id lạ, đặt đầu danh sách) — phải lọc bằng slug truyện hiện tại.

/// Trang danh sách — 1 item `div.item-manga`, bìa `img.image-item`.
String toptruyenzone2ListingHtml() {
  return '''
<html><body>
  <div class="item-manga">
    <a class="title-manga" href="/truyen-tranh/vu-luyen-dien-phong/1001" data-id="1001">Vũ Luyện Điện Phong</a>
    <img class="image-item" src="//s01.anhvip.xyz/covers/vu-luyen-dien-phong.jpg">
    <div class="caption"><li class="chapter-detail"><a class="chapter">Chương 5</a></li></div>
  </div>
</body></html>''';
}

/// Trang chi tiết — dòng spam `display:none` (index 0) trỏ sang truyện khác,
/// sau đó chương thật liệt kê mới-trước (120, 119 → `oldestFirst`).
String toptruyenzone2DetailHtml({
  String slug = 'vu-luyen-dien-phong',
  String comicId = '1001',
}) {
  return '''
<html><body>
  <h1 class="title-manga">Vũ Luyện Điện Phong</h1>
  <img class="image-comic" src="//s01.anhvip.xyz/covers/$slug.jpg">
  <div class="detail-summary"><p>Bộ truyện Vũ Luyện Điện Phong thử nghiệm.</p></div>
  <div id="list-chapter-dt">
    <li class="row" style="display: none">
      <a class="chapter" href="/truyen-tranh/vo-luyen-dinh-phong/chapter-2507/574633"
         data-chapter="699" data-id="9999">Chương 699</a>
    </li>
    <li class="row">
      <a class="chapter" href="/truyen-tranh/$slug/chapter-120/$comicId"
         data-chapter="120" data-id="$comicId">Chương 120</a>
    </li>
    <li class="row">
      <a class="chapter" href="/truyen-tranh/$slug/chapter-119/$comicId"
         data-chapter="119" data-id="$comicId">Chương 119</a>
    </li>
  </div>
</body></html>''';
}

/// Trang đọc — 2 ảnh `img` trong `.page-chapter`, URL protocol-relative
/// `//s12.anhvip.xyz/...` (phải prefix `https:`).
String toptruyenzone2ReaderHtml() {
  return '''
<html><body>
  <div class="list-image-detail">
    <div class="page-chapter"><img src="//s12.anhvip.xyz/img/trang/1.webp"></div>
    <div class="page-chapter"><img src="//s12.anhvip.xyz/img/trang/2.webp"></div>
  </div>
</body></html>''';
}

/// Router toptruyenzone2: ghi lại URL rồi trả HTML theo đường dẫn.
MockClient toptruyenzone2Client({required List<Uri> calls}) =>
    MockClient((req) async {
      calls.add(req.url);
      http.Response ok(String body) =>
          http.Response.bytes(utf8.encode(body), 200);
      final path = req.url.path;
      if (path == '/tim-truyen') return ok(toptruyenzone2ListingHtml());
      // Trang đọc chứa `/chapter-` — trả reader; còn lại là chi tiết.
      if (path.contains('/chapter-')) return ok(toptruyenzone2ReaderHtml());
      return ok(toptruyenzone2DetailHtml());
    });

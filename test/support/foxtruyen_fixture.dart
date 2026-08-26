import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// HTML mẫu cho engine TruyenQQBase bên phía `foxtruyen2.com` — cắt theo cấu
/// trúc thật (đã probe 2026-08-26): listing `div.item_home`, detail
/// `fx-cover`/`fx-chap-list`, ảnh trang `img.lazy` trong `content_detail`, và
/// search bắt buộc token `input#csrf-token`. Không test nào chạm mạng.

const foxSearchPath = '/frontend/search/search';

/// Trang danh sách — bìa chỉ có `data-src` (lazy-load), tiêu đề ở `a.book_name`.
String foxListingHtml(int count) {
  final items = List.generate(count, (i) {
    final n = i + 1;
    return '''
    <div class="item_home">
      <a class="book_name" href="/truyen-tranh/truyen-$n-10$n" title="Truyện $n">Truyện $n</a>
      <div class="image_home"><img data-src="https://cdn.fox/anh/truyen-$n.jpg" alt="Truyện $n"></div>
      <a class="fs14 cl99" href="/truyen-tranh/truyen-$n-10$n/chuong-${n * 7}">Chương ${n * 7}</a>
    </div>''';
  }).join('\n');
  return '<html><body><div class="list_home">$items</div></body></html>';
}

/// Trang chi tiết — chương liệt kê mới-trước (3, 2, 1 → cần `oldestFirst`).
String foxDetailHtml({String slug = 'bach-luyen-thanh-than'}) {
  return '''
<html><body>
  <div class="fx-cover"><img class="fx-cover__img" data-src="https://cdn.fox/bia/$slug.jpg" alt="bia"></div>
  <h1 itemprop="name">Bách Luyện Thành Thần</h1>
  <div id="fx-syn-text">
    <p>Title: Bách Luyện Thành Thần là bộ truyện thử nghiệm.</p>
  </div>
  <ul class="fx-chap-list">
    <li><a class="fx-chap-item__name" href="/truyen-tranh/$slug/chuong-3">Chương 3</a></li>
    <li><a class="fx-chap-item__name" href="/truyen-tranh/$slug/chuong-2">Chương 2</a></li>
    <li><a class="fx-chap-item__name" href="/truyen-tranh/$slug/chuong-1">Chương 1</a></li>
  </ul>
</body></html>''';
}

/// Trang đọc — 2 ảnh thật `img.lazy` trong `content_detail` (1 ảnh dùng src
/// nháy đơn như site thật) + 1 ảnh `img.lazy` bên ngoài làm mồi để đảm bảo
/// phải scope vào `content_detail`, không quét cả trang.
String foxReaderHtml() {
  return '''
<html><body>
  <div class="content_detail content_detail_manga">
    <img class="lazy" data-src="https://cdn.fox/trang/1.jpg">
    <img class="lazy" src='https://cdn.fox/trang/2.jpg'>
  </div>
  <div class="ads">
    <img class="lazy" src="https://cdn.fox/decoy/3.jpg">
    <img src="https://cdn.fox/decoy/4.jpg">
  </div>
</body></html>''';
}

/// Homepage — token CSRF ở `input#csrf-token`.
String foxHomepageHtml({String token = 'csrf-token-xyz'}) =>
    '<html><body><input id="csrf-token" value="$token"></body></html>';

/// Kết quả tìm kiếm — parse chung với truyenqq (`p.name`, `div.search_avatar
/// img`, `a[href*="truyen-tranh"]`); mục `.no_result` không có link truyện nên
/// bị lọc.
String foxSearchHtml() {
  return '''
<html><body><ul id="root">
  <li>
    <a href="/truyen-tranh/ket-qua-1-1"><img data-src="https://cdn.fox/search/1.jpg"></a>
    <p class="name">Kết quả tìm kiếm 1</p>
    <div class="search_avatar"><img data-src="https://cdn.fox/search/a1.jpg"></div>
  </li>
  <li class="no_result">Không tìm thấy</li>
</ul></body></html>''';
}

/// Router foxtruyen: ghi lại URL/body/header rồi trả HTML mẫu theo đường dẫn.
/// Phân biệt trang chi tiết với trang đọc bằng số đoạn sau `/truyen-tranh/`.
MockClient foxtruyenClient({
  required List<Uri> calls,
  List<String>? bodies,
  List<Map<String, String>>? requestHeaders,
  int listItems = 3,
}) => MockClient((req) async {
  calls.add(req.url);
  bodies?.add(req.body);
  requestHeaders?.add(req.headers.map((k, v) => MapEntry(k.toLowerCase(), v)));
  final path = req.url.path;
  http.Response ok(String body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(body), status);
  if (path == foxSearchPath) return ok(foxSearchHtml());
  if (path.startsWith('/truyen-tranh/')) {
    final segs = path.split('/').where((s) => s.isNotEmpty).toList();
    return ok(segs.length > 2 ? foxReaderHtml() : foxDetailHtml());
  }
  if (path == '/') return ok(foxHomepageHtml());
  return ok(foxListingHtml(listItems));
});

// ---------------------------------------------------------------- truyenqq

/// Trang danh sách truyenqq (selector cũ) — dùng để chứng minh engine tham số
/// hoá để nguồn truyenqq vẫn parse y hệt với config mặc định.
String truyenqqListingHtml() {
  return '''
<html><body><ul class="list_grid grid">
  <li>
    <div class="book_name"><h3><a href="/truyen-tranh/qq-truyen-1-101" title="QQ Truyện 1">QQ Truyện 1</a></h3></div>
    <div class="book_avatar"><img src="https://cdn.qq/anh/qq-1.jpg"></div>
    <div class="last_chapter"><a href="/truyen-tranh/qq-truyen-1-101/chuong-5">Chương 5</a></div>
  </li>
</ul></body></html>''';
}

/// Router truyenqq tối thiểu: listing + search (không token), chỉ để regression
/// offline chứng minh truyenqq giữ hành vi cũ.
MockClient truyenqqClient({
  required List<Uri> calls,
  List<String>? bodies,
  List<Map<String, String>>? requestHeaders,
}) => MockClient((req) async {
  calls.add(req.url);
  bodies?.add(req.body);
  requestHeaders?.add(req.headers.map((k, v) => MapEntry(k.toLowerCase(), v)));
  final path = req.url.path;
  http.Response ok(String body) => http.Response.bytes(utf8.encode(body), 200);
  if (path == '/frontend/search/search') return ok(foxSearchHtml());
  if (path.contains('truyen-moi')) return ok(truyenqqListingHtml());
  return http.Response('', 404);
});

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// HTML mẫu cho nguồn TruyenQQ.vn `truyenqq.com.vn` — cắt theo cấu trúc thật
/// (đã probe 2026-08-26): listing `div.item` (hot/genre: `<a>` bọc `img +
/// div.caption h3`; search: `div.cover a` + `div.info h3`), detail
/// `h1[itemprop=name]` + `img[itemprop=image]` + `[itemprop=description] p`,
/// chương `div.item-name a.chapter-name`, ảnh trang `div.reading-content
/// img.lazy` lấy `data-src` (src là placeholder). Không test nào chạm mạng.
///
/// Bẫy cốt lõi: site **không phân trang** — `fetchManga` luôn trả `/truyen-hot`
/// và bỏ qua tham số page.

/// Trang danh sách `/truyen-hot` — item `div.item` với `<a>` bọc img + caption.
String truyenqqvnListingHtml() {
  return '''
<html><body>
  <div class="item">
    <a href="/bac-than-thien-su">
      <img src="https://s53.cc3t.net/covers/bac-than-thien-su.jpg">
      <div class="caption"><h3>Bắc Thần Thiên Sứ</h3><p>Chương 80</p></div>
    </a>
  </div>
  <div class="item">
    <a href="/ton-than-tai-dang-ky-cho-chi">
      <img data-src="https://s53.cc3t.net/covers/ton-than-tai-dang-ky-cho-chi.jpg">
      <div class="caption"><h3>Tôn Thần Tại Đăng Ký Cho Chi</h3><p>Chương 45</p></div>
    </a>
  </div>
</body></html>''';
}

/// Kết quả tìm kiếm — cấu trúc `div.cover a` + `div.info h3` (khác listing).
String truyenqqvnSearchHtml() {
  return '''
<html><body>
  <div class="item">
    <div class="cover"><a href="/dai-chien-dau-la"><img src="https://s53.cc3t.net/covers/dai-chien-dau-la.jpg"></a></div>
    <div class="info"><h3>Đại Chiến Đấu La</h3></div>
  </div>
</body></html>''';
}

/// Trang chi tiết — chương `div.item-name a.chapter-name`, href `/{slug}/chapter-{N}`,
/// liệt kê mới-trước (10, 9 → `oldestFirst`).
String truyenqqvnDetailHtml({String slug = 'bac-than-thien-su'}) {
  return '''
<html><body>
  <h1 itemprop="name">Bắc Thần Thiên Sứ</h1>
  <img itemprop="image" src="https://s53.cc3t.net/covers/$slug.jpg">
  <div itemprop="description"><p>Bắc Thần Thiên Sứ là bộ truyện thử nghiệm.</p></div>
  <div>
    <div class="item-name"><a class="chapter-name" href="/$slug/chapter-10">Chương 10</a></div>
    <div class="item-name"><a class="chapter-name" href="/$slug/chapter-9">Chương 9</a></div>
  </div>
</body></html>''';
}

/// Trang đọc — ảnh `img.lazy` lấy `data-src` (src là placeholder), CDN
/// `cc3t.net`; 1 ảnh mồi ngoài `reading-content` phải bị bỏ.
String truyenqqvnReaderHtml({String slug = 'bac-than-thien-su'}) {
  return '''
<html><body>
  <div class="reading-content">
    <img class="lazy" data-src="https://s53.cc3t.net/chapters/$slug/10/1.jpg" src="placeholder.jpg">
    <img class="lazy" src="https://s53.cc3t.net/chapters/$slug/10/2.jpg">
    <img class="lazy" data-src="https://s53.cc3t.net/chapters/$slug/10/3.jpg" src="loading.svg">
  </div>
  <div class="ads"><img class="lazy" data-src="https://s53.cc3t.net/decoy/top.jpg"></div>
</body></html>''';
}

/// Router truyenqqvn: ghi lại URL rồi trả HTML theo đường dẫn.
MockClient truyenqqvnClient({required List<Uri> calls}) =>
    MockClient((req) async {
      calls.add(req.url);
      http.Response ok(String body) =>
          http.Response.bytes(utf8.encode(body), 200);
      final path = req.url.path;
      if (path == '/truyen-hot') return ok(truyenqqvnListingHtml());
      if (path == '/tim-kiem') return ok(truyenqqvnSearchHtml());
      // Trang đọc chứa `/chapter-` — trả reader; còn lại là chi tiết.
      if (path.contains('/chapter-')) return ok(truyenqqvnReaderHtml());
      return ok(truyenqqvnDetailHtml());
    });

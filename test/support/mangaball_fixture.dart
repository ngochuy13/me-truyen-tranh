import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// JSON/HTML mẫu cho nguồn MangaBall — cắt theo đúng API cookie+CSRF đã probe
/// (verify 2026-08-25). Bootstrap `GET /` trả cookie jar + meta csrf-token;
/// mọi POST kèm token. Không test nào ở đây chạm mạng.

/// Trang chủ — mang CSRF token + Set-Cookie để client giữ cookie.
String bootstrapHtml({String token = 'csrf-abc123'}) =>
    '''
<html>
<head><meta name="csrf-token" content="$token"></head>
<body></body>
</html>''';

/// Kết quả `POST /api/v1/title/search/` — danh sách truyện.
String titleListJson(int count) => jsonEncode({
  'data': List.generate(count, (i) {
    final n = i + 1;
    return {
      'id': '5f000000000000000000000${n.toString().padLeft(2, '0')}',
      'title': 'Truyện $n',
      'thumbnailUrl': 'https://cdn.mangaball.example/storage/$n/cover.jpg',
    };
  }),
});

/// Kết quả `POST /api/v1/chapter/chapter-listing-by-title-id/` — danh sách
/// translation. Lẫn tiếng Việt + tiếng Anh để test phải lọc `language == vi`.
String chapterListingJson({bool withEnglish = true}) => jsonEncode({
  'data': List.generate(3, (i) {
    final n = i + 1;
    final isEn = withEnglish && n == 3;
    return {
      'id': 't-$n',
      'chapter': '$n',
      'title': 'Chương $n',
      'language': isEn ? 'English' : 'vi',
      'createdAt': '2026-08-0${n + 1}T00:00:00Z',
    };
  }),
});

/// Trang chương — nhúng biến JS `chapterImages` (mảng URL, tương đối đúng
/// cách site trả). Kèm icon nhóm để test bỏ qua.
String chapterDetailHtml(int count) {
  final imgs = List.generate(
    count,
    (i) =>
        '"https://bulbasaur.poke-black-and-white.example/storage/$i/${i + 1}.jpg"',
  ).join(',');
  return '''
<html><body>
<img src="/storage/groups/icons/grp.png">
<script>
  var chapterImages = [$imgs];
  var somethingElse = 1;
</script>
</body></html>''';
}

/// Router — bootstrap xong rồi trả theo path/body.
MockClient mangaballClient({
  required List<Uri> calls,
  List<http.Request>? requests,
  List<Map<String, String>>? requestHeaders,
  int listItems = 3,
  int pageImages = 3,
  bool hasImages = true,
  String csrfToken = 'csrf-abc123',
  bool grantToken = true,
  int titleSearchStatus = 200,
}) => MockClient((req) async {
  calls.add(req.url);
  requests?.add(req);
  requestHeaders?.add(req.headers);
  http.Response ok(String body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(body), status);

  if (req.method == 'GET' && req.url.path == '/') {
    return http.Response.bytes(
      // grantToken=false → bootstrap trả HTML KHÔNG có csrf-token, hệt bẫy
      // "thiếu CSRF" ngoài đời; cookie vẫn set để client giữ jar.
      utf8.encode(bootstrapHtml(token: grantToken ? csrfToken : '')),
      200,
      headers: {'set-cookie': 'mangaball_session=abc; Path=/'},
    );
  }
  if (req.method == 'POST' && req.url.path == '/api/v1/title/search/') {
    if (!grantToken) return ok('{}', 403);
    return ok(titleListJson(listItems), titleSearchStatus);
  }
  if (req.method == 'POST' &&
      req.url.path == '/api/v1/chapter/chapter-listing-by-title-id/') {
    if (!grantToken) return ok('{}', 403);
    return ok(chapterListingJson());
  }
  if (req.method == 'GET' && req.url.path.startsWith('/chapter-detail/')) {
    return ok(
      hasImages ? chapterDetailHtml(pageImages) : '<html><body></body></html>',
    );
  }
  return ok('{}');
});

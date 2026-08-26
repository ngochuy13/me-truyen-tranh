import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// JSON mẫu cho nguồn SuicaoDex — cắt theo đúng dạng WeebDex-compatible
/// (đã probe thật, verify 2026-08-25). Không test nào ở đây chạm mạng.

/// Danh sách truyện `/manga?limit=&page=`.
String mangaListJson(int count) => jsonEncode({
  'result': 'ok',
  'data': List.generate(count, (i) {
    final n = i + 1;
    return {
      'id': 'manga-id-$n',
      'title': 'Truyện $n',
      'alt_titles': {
        'vi': ['Truyện Việt $n'],
        'en': ['Story $n'],
      },
      'relationships': {
        'authors': [
          {'name': 'Tác giả $n'},
        ],
        'cover': {'id': 'cover-$n', 'ext': '.jpg'},
      },
    };
  }),
});

/// Trang chi tiết `/manga/{id}` — giữ các field mà mapper đọc.
Map<String, dynamic> mangaDetailJson({
  String id = 'irivh10nic',
  String title = 'Darwin Jihen',
  String description = 'Mô tả truyện thử.\n___\nPhần hai.',
}) => {
  'result': 'ok',
  'data': <String, dynamic>{
    'id': id,
    'title': title,
    'alt_titles': {
      'vi': ['Darwin - Bản việt'],
    },
    'description': description,
    'status': 'ongoing',
    'relationships': {
      'authors': [
        {'name': 'Umezawa'},
      ],
      'cover': {'id': 'cover-xyz', 'ext': 'png'},
    },
  },
};

/// Danh sách chương `/manga/{id}/chapters?order=desc` — mới trước đúng thật.
String chapterListJson(List<int> nums) => jsonEncode({
  'result': 'ok',
  'total': nums.length,
  'data': nums.map((n) {
    return {
      'id': 'chap-$n',
      'chapter': '$n',
      'title': n.isOdd ? 'Chương $n' : '',
      'language': 'vi',
      'publishAt': '2026-08-0${n % 9 + 1}T00:00:00.000Z',
      'relationships': {
        'groups': [
          {'name': 'Nhóm dịch'},
        ],
      },
    };
  }).toList(),
});

/// Trang chương `/chapter/{id}` — `node` là prefix CDN, `data` là danh sách
/// page có `name`. Cố ý node khác host để test phải lấy node thật.
String chapterDetailJson(int count, {String? node}) => jsonEncode({
  'result': 'ok',
  'node': node ?? 'https://cdn.suicaodex.example',
  'id': 'amejc1zkg9',
  'data': List.generate(count, (i) => {'name': '${i + 1}-2fbe.webp'}),
});

/// Router — ghi lại mọi URL rồi trả JSON mẫu theo path.
MockClient suicaodexClient({
  required List<Uri> calls,
  int listItems = 3,
  List<int> chapterNums = const [3, 2, 1],
  int pageImages = 3,
  bool hasImages = true,
}) => MockClient((req) async {
  calls.add(req.url);
  final path = req.url.path;
  http.Response ok(String body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(body), status);
  final segs = path.split('/').where((s) => s.isNotEmpty).toList();
  // /chapter/{id}
  if (segs.isNotEmpty && segs.first == 'chapter') {
    return ok(
      hasImages
          ? chapterDetailJson(pageImages)
          : jsonEncode({'result': 'ok', 'node': 'https://cdn.x', 'data': []}),
    );
  }
  // /manga/{id}/chapters
  if (segs.length == 3 && segs[0] == 'manga' && segs[2] == 'chapters') {
    return ok(chapterListJson(chapterNums));
  }
  // /manga/{id}
  if (segs.length == 2 && segs[0] == 'manga') {
    return ok(jsonEncode(mangaDetailJson(id: segs[1])));
  }
  // /manga (list / search)
  if (segs.isNotEmpty && segs.first == 'manga') {
    return ok(mangaListJson(listItems));
  }
  return ok('{}');
});

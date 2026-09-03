import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/comick/comick_source.dart';

/// Nguồn ComicK — offline trên JSON mẫu (đã probe thật 2026-08-26).
/// Chặng mạng thật ở `comick_live_test.dart` (tag `live`).
void main() {
  group('comick', () {
    late List<Uri> calls;
    late ComickBackend bk;

    setUp(() {
      calls = <Uri>[];
      bk = ComickBackend(client: comickClient(calls: calls));
    });

    test('C1: danh sách gọi /api/chapters/latest?lang=vi&page=N', () async {
      final list = await bk.fetchManga(const MangaFilter(), page: 2);

      expect(calls.last.path, '/api/chapters/latest');
      expect(calls.last.queryParameters['lang'], 'vi');
      expect(calls.last.queryParameters['page'], '2');
      expect(list, hasLength(2));
      expect(list.first.id, 'ryuu-no-nanakuni-to-minashigo-no-juana');
      expect(list.first.title, 'Ryuu no Nanakuni to Minashigo no Juana');
    });

    test('C2: bìa + rating map từ feed item', () async {
      final list = await bk.fetchManga(const MangaFilter());

      expect(
        list.first.coverUrl,
        'https://cdn1.comicknew.pictures/'
        'ryuu-no-nanakuni-to-minashigo-no-juana/covers/101b409e.webp',
      );
      // rating field (1–10 float) map sang Manga.rating.
      expect(list.first.rating, 8.9);
      expect(list.first.latestChapter, '9');
    });

    test('C3: search trả rỗng vì bị CF chặn (TODO)', () async {
      final r = await bk.searchManga('darwin');
      expect(r, isEmpty);
      expect(calls, isEmpty, reason: 'search không được gọi mạng');
    });

    test('C4: chi tiết map từ chapter.comic của chương đầu', () async {
      final m = await bk.fetchMangaDetail('00-solo-leveling');

      expect(m.id, '00-solo-leveling');
      expect(m.title, 'Solo Leveling');
      // description nhúng <p> phải được strip.
      expect(m.description, startsWith('10 years ago'));
      expect(m.description, isNot(contains('<p')));
      expect(m.authors, contains('REDICE Studio'));
      expect(m.coverUrl, isNotNull);
      expect(m.coverUrl, startsWith('https://cdn1.comicknew.pictures/'));
    });

    test('C5: chương gọi chapter-list, đảo về cũ → mới', () async {
      final chs = await bk.fetchChapters('00-solo-leveling');

      expect(calls.last.queryParameters['lang'], 'vi');
      expect(chs.map((c) => c.number), [
        '1',
        '2',
        '3',
      ], reason: 'API trả mới-trước (id giảm) phải đảo về cũ → mới');
      expect(chs.first.number, '1');
      expect(chs.first.id, '/api/comics/00-solo-leveling/aaa111-chapter-1-vi');
    });

    test('C6: trang chương đọc chapter.images[] → URL tuyệt đối', () async {
      final pages = await bk.fetchChapterPages(
        '/api/comics/00-solo-leveling/aaa111-chapter-1-vi',
      );

      expect(pages, hasLength(2));
      expect(
        pages.first,
        'https://cdn1.comicknew.pictures/00-solo-leveling/1_1.0/vi/caee121c/0.webp',
      );
    });

    test('C7: referer bắt buộc cho ảnh', () {
      expect(bk.referer, 'https://comick.live/');
    });

    test('C8: lỗi non-2xx ném ApiException', () async {
      final bkErr = ComickBackend(
        client: comickClient(calls: <Uri>[], failStatus: 404),
      );
      await expectLater(
        bkErr.fetchManga(const MangaFilter()),
        throwsA(isA<ApiException>()),
      );
    });
  });
}

// ------------------------------------------------------------------ Fixture

/// Feed mới cập nhật `/api/chapters/latest`.
String latestFeedJson() => jsonEncode({
  'data': [
    {
      'id': 14859,
      'slug': 'ryuu-no-nanakuni-to-minashigo-no-juana',
      'title': 'Ryuu no Nanakuni to Minashigo no Juana',
      'default_thumbnail':
          'https://cdn1.comicknew.pictures/ryuu-no-nanakuni-to-minashigo-no-juana/covers/101b409e.webp',
      'content_rating': 'safe',
      'is_ended': false,
      'rating': 8.9,
      'chapter_latest_by_langs': {
        'vi': {'hid': 'M36sLFx', 'chapter_number': '9'},
      },
    },
    {
      'id': 9999,
      'slug': 'another-title',
      'title': 'Another Title',
      'default_thumbnail':
          'https://cdn1.comicknew.pictures/another/covers/x.webp',
      'content_rating': 'safe',
      'is_ended': false,
      'rating': 7.2,
    },
  ],
});

/// Mô tả nhúng `<p>` để test strip HTML.
const _desc =
    '<p class="mantine-focus-auto">10 years ago, after &ldquo;the Gate&rdquo; '
    'the world changed.</p>';

/// Danh sách chương mới-trước (id giảm dần).
String chapterListJson(String slug) => jsonEncode({
  'data': [
    {'id': 3270831, 'hid': 'ccc333', 'chap': '3', 'lang': 'vi'},
    {'id': 3269888, 'hid': 'bbb222', 'chap': '2', 'lang': 'vi'},
    {'id': 3275122, 'hid': 'aaa111', 'chap': '1', 'lang': 'vi'},
  ],
});

/// Trang chương — `chapter.images[]` như probe thật.
String chapterDetailJson(String slug) => jsonEncode({
  'chapter': {
    'hid': 'aaa111',
    'chap': '1',
    'lang': 'vi',
    'images': [
      {
        'h': 1834,
        'w': 720,
        'name': 'image 1',
        'url': 'https://cdn1.comicknew.pictures/$slug/1_1.0/vi/caee121c/0.webp',
      },
      {
        'h': 2000,
        'w': 720,
        'name': 'image 2',
        'url': 'https://cdn1.comicknew.pictures/$slug/1_1.0/vi/caee121c/1.webp',
      },
    ],
  },
});

/// Router — ghi lại mọi URL rồi trả JSON mẫu theo path.
MockClient comickClient({
  required List<Uri> calls,
  int failStatus = 0,
}) => MockClient((req) async {
  calls.add(req.url);
  if (failStatus != 0) {
    return http.Response('err', failStatus);
  }
  final segs = req.url.path.split('/').where((s) => s.isNotEmpty).toList();
  http.Response ok(String body) => http.Response.bytes(utf8.encode(body), 200);

  // /api/chapters/latest (feed list)
  if (segs.length == 3 &&
      segs[0] == 'api' &&
      segs[1] == 'chapters' &&
      segs[2] == 'latest') {
    return ok(latestFeedJson());
  }

  // /api/comics/{slug}/{hid}-chapter-{chap}-{lang}  (trang chương)
  // segment cuối chứa "-chapter-".
  final last = segs.last;
  if (segs.length == 4 &&
      segs[0] == 'api' &&
      segs[1] == 'comics' &&
      last.contains('-chapter-')) {
    final slug = segs[2];
    final body = chapterDetailJson(slug);
    // Chi tiết (fetchMangaDetail) đọc chapter.comic từ cùng response này.
    return ok(
      jsonEncode({
        ...(jsonDecode(body) as Map<String, dynamic>),
        'chapter': {
          ...((jsonDecode(body) as Map<String, dynamic>)['chapter']
              as Map<String, dynamic>),
          'comic': {
            'id': 41161,
            'title': 'Solo Leveling',
            'slug': slug,
            'description': _desc,
            'author_names': 'Gi So-Ryeong, REDICE Studio, h-goon',
            'default_thumbnail':
                'https://cdn1.comicknew.pictures/$slug/covers/48810d64.webp',
            'content_rating': 'safe',
            'genres': [1, 2, 3],
          },
        },
      }),
    );
  }

  // /api/comics/{slug}/chapter-list
  if (segs.length == 4 &&
      segs[0] == 'api' &&
      segs[1] == 'comics' &&
      segs[3] == 'chapter-list') {
    return ok(chapterListJson(segs[2]));
  }

  return ok('{}');
});

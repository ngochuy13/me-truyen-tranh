import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/mangaball/mangaball_source.dart';

import 'support/mangaball_fixture.dart';

/// Nguồn MangaBall — offline trên API cookie+CSRF mẫu (đã probe).
/// Chặng mạng thật ở `mangaball_live_test.dart` (tag `live`).
void main() {
  group('mangaball', () {
    test('M1: trước POST phải bootstrap GET / lấy CSRF rồi gửi kèm', () async {
      final calls = <Uri>[];
      final requests = <http.Request>[];
      final bk = MangaballBackend(
        client: mangaballClient(calls: calls, requests: requests),
      );

      await bk.fetchManga(const MangaFilter());

      expect(requests.first.url.path, '/', reason: 'bootstrap trước');
      expect(requests.first.method, 'GET');
      expect(requests.last.url.path, '/api/v1/title/search/');
      expect(requests.last.method, 'POST');
      expect(
        requests.last.headers['X-CSRFToken'] ??
            requests.last.headers['x-csrftoken'],
        'csrf-abc123',
        reason: 'POST phải kèm CSRF token đọc từ meta',
      );
      expect(
        requests.last.body,
        'search_type=getRecentlyUpdatedChapter&page=1',
      );
    });

    test(
      'M2: BẪY — thiếu CSRF token thì API 403 phải ném, không trả rỗng về UI',
      () async {
        // bootstrap GET / vẫn trả cookie nhưng HTML không có meta csrf-token.
        final bk = MangaballBackend(
          client: mangaballClient(calls: <Uri>[], grantToken: false),
        );

        await expectLater(
          bk.fetchManga(const MangaFilter()),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403),
          ),
        );
      },
    );

    test('M3: danh sách parse id 24-hex + cover tương đối nối site', () async {
      final bk = MangaballBackend(client: mangaballClient(calls: <Uri>[]));

      final list = await bk.fetchManga(const MangaFilter());

      expect(list, hasLength(3));
      expect(list.first.title, 'Truyện 1');
      expect(
        list.first.coverUrl,
        'https://cdn.mangaball.example/storage/1/cover.jpg',
      );
    });

    test('M4: chương phải lọc language == vi, bỏ bản khác ngôn ngữ', () async {
      final requests = <http.Request>[];
      final bk = MangaballBackend(
        client: mangaballClient(calls: <Uri>[], requests: requests),
      );

      final chs = await bk.fetchChapters('5f00000000000000000000001');

      expect(
        requests.last.url.path,
        '/api/v1/chapter/chapter-listing-by-title-id/',
      );
      expect(requests.last.body, 'title_id=5f00000000000000000000001');
      expect(chs.map((c) => c.number), [
        '1',
        '2',
      ], reason: 'chương 3 là English phải bị lọc đi');
    });

    test(
      'M5: trang chương đọc biến chapterImages (không regex hardcode)',
      () async {
        final bk = MangaballBackend(
          client: mangaballClient(calls: <Uri>[], pageImages: 4),
        );

        final pages = await bk.fetchChapterPages('t-1');

        expect(pages, hasLength(4));
        expect(
          pages.first,
          'https://bulbasaur.poke-black-and-white.example/storage/0/1.jpg',
        );
        expect(
          pages.join(),
          isNot(contains('groups/icons')),
          reason: 'icon nhóm là ảnh scanlation, không phải trang đọc',
        );
      },
    );

    test('M6: trang chương không có ảnh nào thì ném ApiException', () async {
      final bk = MangaballBackend(
        client: mangaballClient(calls: <Uri>[], hasImages: false),
      );

      await expectLater(
        bk.fetchChapterPages('t-9'),
        throwsA(isA<ApiException>()),
      );
    });

    test('M7: không cần Referer cho ảnh', () {
      expect(MangaballBackend().referer, isNull);
    });
  });
}

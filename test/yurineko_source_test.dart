import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/yurineko/yurineko_source.dart';

/// Engine Yurineko — JSON API list/detail/chapters + ảnh XOR. Chạy hoàn toàn
/// offline trên JSON mẫu, không chạm mạng (phần mạng thật ở `live_test`).
void main() {
  // Một mảng `data` với 2 truyện: bìa tuyệt đối + bìa tương đối.
  Map<String, dynamic> listBody() => {
    'data': [
      {
        'id': 'truyen-1',
        'title': 'Truyện 1',
        'description': 'Mô tả truyện 1.',
        'thumbnailUrl': 'https://cdn.example.com/cover/1.webp',
        'genres': ['Hành động', 'Phiêu lưu'],
        'authors': ['Tác giả A'],
        'status': 'ongoing',
        'rating': 8.5,
      },
      {
        'id': 'truyen-2',
        'title': 'Truyện 2',
        'description': 'Mô tả truyện 2.',
        // Bìa TƯƠNG ĐỐI — phải prefix base host.
        'thumbnailUrl': '/uploads/cover/2.webp',
      },
    ],
  };

  MockClient yurinekoClient({required List<Uri> calls}) => MockClient((
    req,
  ) async {
    calls.add(req.url);
    http.Response ok(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(body is String ? body : jsonEncode(body)),
      status,
    );

    final path = req.url.path;
    if (path.startsWith('/api/v1/mangas/')) {
      final rest = path.substring('/api/v1/mangas/'.length);
      if (rest.endsWith('/chapters')) {
        return ok({
          'data': [
            {'id': 'c-3', 'number': '3', 'title': 'Chương 3', 'pageCount': 5},
            {'id': 'c-2', 'number': '2', 'title': 'Chương 2', 'pageCount': 5},
            {'id': 'c-1', 'number': '1', 'title': 'Chương 1', 'pageCount': 5},
          ],
        });
      }
      // detail của truyện-1
      return ok(listBody()['data'][0]);
    }
    if (path == '/api/v1/mangas') return ok(listBody());
    if (path.startsWith('/api/v1/chapters/')) {
      return ok({
        'data': {
          'images': [
            'https://img.yurineko.com/1.webp',
            'https://img.yurineko.com/2.webp',
          ],
        },
      });
    }
    return ok({'data': []});
  });

  group('danh sách & chi tiết', () {
    test(
      'Y1: list gọi đúng /api/v1/mangas?page=N và map bìa tuyệt đối',
      () async {
        final calls = <Uri>[];
        final bk = YurinekoBackend(client: yurinekoClient(calls: calls));

        final list = await bk.fetchManga(const MangaFilter(), page: 2);

        expect(calls.single.path, '/api/v1/mangas');
        expect(calls.single.queryParameters['page'], '2');
        expect(list, hasLength(2));
        expect(list.first.title, 'Truyện 1');
        expect(list.first.id, 'truyen-1');
        expect(list.first.coverUrl, 'https://cdn.example.com/cover/1.webp');
        expect(list.first.genres, contains('Hành động'));
        expect(list.first.authors, contains('Tác giả A'));
        expect(list.first.rating, 8.5);
      },
    );

    test('Y2: bìa tương đối được prefix baseHost', () async {
      final bk = YurinekoBackend(client: yurinekoClient(calls: <Uri>[]));
      final list = await bk.fetchManga(const MangaFilter());
      expect(
        list.last.coverUrl,
        'https://yurinekoz.com/uploads/cover/2.webp',
        reason: 'URL không bắt đầu http thì phải nối vào base host',
      );
    });

    test('Y3: detail map title', () async {
      final bk = YurinekoBackend(client: yurinekoClient(calls: <Uri>[]));
      final m = await bk.fetchMangaDetail('truyen-1');
      expect(m.title, 'Truyện 1');
      expect(m.id, 'truyen-1');
    });

    test('Y4: search gọi ?search=<kw>', () async {
      final calls = <Uri>[];
      final bk = YurinekoBackend(client: yurinekoClient(calls: calls));
      final r = await bk.searchManga('truyện');
      expect(calls.single.path, '/api/v1/mangas');
      expect(calls.single.queryParameters['search'], 'truyện');
      expect(r, hasLength(2));
    });
  });

  group('chương', () {
    test('Y5: chương API trả mới → cũ được chuẩn hoá cũ → mới', () async {
      final bk = YurinekoBackend(client: yurinekoClient(calls: <Uri>[]));
      final chapters = await bk.fetchChapters('truyen-1');
      expect(chapters, hasLength(3));
      expect(
        chapters.first.number,
        '1',
        reason: 'hợp đồng fetchChapters cũ → mới',
      );
      expect(chapters.last.number, '3');
      expect(chapters.first.title, 'Chương 1');
    });

    test('Y6: danh sách chương đã xuôi thì giữ nguyên', () async {
      // API trả 1,2,3 — oldestFirst phải đứng yên.
      final calls = <Uri>[];
      final bk = YurinekoBackend(
        client: MockClient((req) async {
          calls.add(req.url);
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'data': [
                  {'id': 'c-1', 'number': '1', 'title': 'Chương 1'},
                  {'id': 'c-2', 'number': '2', 'title': 'Chương 2'},
                  {'id': 'c-3', 'number': '3', 'title': 'Chương 3'},
                ],
              }),
            ),
            200,
          );
        }),
      );
      final chapters = await bk.fetchChapters('truyen-1');
      expect(chapters.map((c) => c.number), ['1', '2', '3']);
    });
  });

  group('trang ảnh', () {
    test('Y7: JSON API trả images[] URL tuyệt đối', () async {
      final bk = YurinekoBackend(client: yurinekoClient(calls: <Uri>[]));
      final pages = await bk.fetchChapterPages('c-1');
      expect(pages, [
        'https://img.yurineko.com/1.webp',
        'https://img.yurineko.com/2.webp',
      ]);
    });

    test('Y8: rơi xuống HTML khi API chương không có images[]', () async {
      final bk = YurinekoBackend(
        client: MockClient((req) async {
          if (req.url.path.startsWith('/api/v1/chapters/')) {
            return http.Response.bytes(
              utf8.encode(jsonEncode({'data': {}})),
              200,
            );
          }
          // Trang chương HTML chứa imgKey + mảng images (/api/img)
          final html = '''
          <html><body>
          <script>self.__next_f.push([1,"abc12345def67890abc12345def67890"])</script>
          <script>window.__rsc = {"images":[{"url":"/api/img/0.webp"},{"url":"/api/img/1.webp"},{"url":"/api/img/2.webp"}]}</script>
          </body></html>
          ''';
          return http.Response.bytes(utf8.encode(html), 200);
        }),
      );

      final pages = await bk.fetchChapterPages('c-1');
      expect(pages, ['/api/img/0.webp', '/api/img/1.webp', '/api/img/2.webp']);
    });

    test('Y9: không đọc được ảnh nào thì ném ApiException', () async {
      final bk = YurinekoBackend(
        client: MockClient((req) async {
          if (req.url.path.startsWith('/api/v1/chapters/')) {
            return http.Response.bytes(
              utf8.encode(jsonEncode({'data': {}})),
              200,
            );
          }
          return http.Response.bytes(utf8.encode('<html></html>'), 200);
        }),
      );
      await expectLater(
        bk.fetchChapterPages('c-1'),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('XOR decode', () {
    test(
      'Y10: key 16 bytes hex, raw = key XOR plaintext → khôi phục plaintext',
      () {
        final bk = YurinekoBackend(client: yurinekoClient(calls: <Uri>[]));
        // imgKey 32 hex = 16 byte key: 0x00..0x0f
        const hexKey = '000102030405060708090a0b0c0d0e0f';
        final plain = Uint8List.fromList(
          List.generate(
            20,
            (i) => (65 + i) % 256,
          ), // "A".. hơn 16 byte để thấy wrap
        );
        final key = Uint8List.fromList(List.generate(16, (i) => i));
        // raw = plain XOR key (mã hoá), decode phải ra plain.
        final encrypted = Uint8List.fromList(
          List.generate(plain.length, (i) => plain[i] ^ key[i % 16]),
        );

        final decoded = bk.xorDecode(encrypted, hexKey);
        expect(decoded, plain);
      },
    );

    test('Y11: RIFF/WEBP signature — decode bytes bắt đầu 52 49 46 46', () {
      final bk = YurinekoBackend(client: yurinekoClient(calls: <Uri>[]));
      const hexKey = '00112233445566778899aabbccddeeff';
      // RAW = ảnh thật (RIFF/WEBP...) XOR key, gửi qua `fetchDecodedImage`.
      const signature = [0x52, 0x49, 0x46, 0x46, 0x57, 0x45, 0x42, 0x50];
      final key = Uint8List.fromList(
        List.generate(
          16,
          (i) => int.parse(hexKey.substring(i * 2, i * 2 + 2), radix: 16),
        ),
      );
      final raw = Uint8List.fromList(
        List.generate(signature.length, (i) => signature[i] ^ key[i % 16]),
      );

      final decoded = bk.xorDecode(raw, hexKey);
      expect(decoded.take(4), [0x52, 0x49, 0x46, 0x46], reason: 'RIFF');
      expect(decoded.skip(4).take(4), [0x57, 0x45, 0x42, 0x50], reason: 'WEBP');
    });

    test(
      'Y12: fetchDecodedImage gửi header X-Ik và trả bytes đã giải mã',
      () async {
        const hexKey = '000102030405060708090a0b0c0d0e0f';
        const signature = [0x52, 0x49, 0x46, 0x46];
        final key = Uint8List.fromList(List.generate(16, (i) => i));
        String? capturedXIk;
        final bk = YurinekoBackend(
          client: MockClient((req) async {
            capturedXIk = req.headers['X-Ik'];
            final raw = Uint8List.fromList(
              List.generate(
                signature.length,
                (i) => signature[i] ^ key[i % 16],
              ),
            );
            return http.Response.bytes(raw, 200);
          }),
        );

        final decoded = await bk.fetchDecodedImage('/api/img/0.webp', hexKey);
        expect(capturedXIk, hexKey, reason: 'thiếu X-Ik là 403');
        expect(decoded.take(4), [0x52, 0x49, 0x46, 0x46]);
      },
    );

    test('Y13: non-2xx ném ApiException (detail/list/pages)', () async {
      final bk = YurinekoBackend(
        client: MockClient(
          (req) async => http.Response.bytes(utf8.encode('{}'), 500),
        ),
      );
      await expectLater(
        bk.fetchManga(const MangaFilter()),
        throwsA(isA<ApiException>()),
      );
      await expectLater(bk.fetchMangaDetail('x'), throwsA(isA<ApiException>()));
    });
  });
}

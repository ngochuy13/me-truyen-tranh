import 'package:flutter_test/flutter_test.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/suicaodex/suicaodex_source.dart';

import 'support/suicaodex_fixture.dart';

/// Nguồn SuicaoDex — offline trên JSON mẫu (WeebDex-compatible, đã probe).
/// Chặng mạng thật ở `suicaodex_live_test.dart` (tag `live`).
void main() {
  group('suicaodex', () {
    late List<Uri> calls;
    late SuicaodexBackend bk;

    setUp(() {
      calls = <Uri>[];
      bk = SuicaodexBackend(client: suicaodexClient(calls: calls));
    });

    test('S1: danh sách gọi /manga?limit=20&page=N', () async {
      final list = await bk.fetchManga(const MangaFilter(), page: 2);

      expect(calls.last.path, '/manga');
      expect(calls.last.queryParameters['limit'], '20');
      expect(calls.last.queryParameters['page'], '2');
      expect(list, hasLength(3));
      expect(list.first.id, 'manga-id-1');
      expect(list.first.title, 'Truyện 1');
    });

    test('S2: bìa lấy từ relationships.cover theo id + ext', () async {
      final list = await bk.fetchManga(const MangaFilter());

      expect(
        list.first.coverUrl,
        'https://i.suicaodex.com/covers/manga-id-1/cover-1.jpg',
        reason: 'host bìa i.suicaodex.com, không phải apiBase',
      );
      expect(list.first.authors, ['Tác giả 1']);
    });

    test('S3: tìm kiếm dùng param title, không phải keyword/q', () async {
      await bk.searchManga('darwin');

      expect(calls.single.queryParameters['title'], 'darwin');
      expect(calls.single.queryParameters.containsKey('keyword'), isFalse);
      expect(calls.single.queryParameters.containsKey('q'), isFalse);
    });

    test('S4: chi tiết đọc title/alt_titles/mô tả strip phân đoạn', () async {
      final m = await bk.fetchMangaDetail('irivh10nic');

      expect(m.title, 'Darwin Jihen');
      expect(
        m.description,
        'Mô tả truyện thử.\n\nPhần hai.',
        reason: 'phải strip dấu ___ phân đoạn',
      );
      expect(
        m.coverUrl,
        'https://i.suicaodex.com/covers/irivh10nic/cover-xyz.png',
      );
    });

    test('S5: chương gọi tlang=vi&order=desc, đảo về cũ → mới', () async {
      final chs = await bk.fetchChapters('irivh10nic');

      expect(
        calls.single.queryParameters['tlang'],
        'vi',
        reason: 'nguồn một-ngôn-ngữ, luôn lọc vi',
      );
      expect(calls.single.queryParameters['order'], 'desc');
      expect(
        chs.map((c) => c.number),
        ['1', '2', '3'],
        reason: 'API trả desc (mới trước) phải đảo về cũ → mới',
      );
      expect(chs.first.id, 'chap-1');
    });

    test('S6: URL ảnh lấy node từ field, không hardcode host', () async {
      final pages = await bk.fetchChapterPages('amejc1zkg9');

      expect(
        pages.first,
        'https://cdn.suicaodex.example/data/amejc1zkg9/1-2fbe.webp',
        reason: 'prefix CDN phải lấy từ node, không hardcode',
      );
      expect(pages, hasLength(3));
    });

    test('S7: chương không có ảnh thì ném ApiException', () async {
      final bk0 = SuicaodexBackend(
        client: suicaodexClient(calls: <Uri>[], hasImages: false),
      );
      await expectLater(
        bk0.fetchChapterPages('amejc1zkg9'),
        throwsA(isA<ApiException>()),
      );
    });

    test('S8: không cần Referer cho ảnh', () {
      expect(bk.referer, isNull);
    });
  });
}

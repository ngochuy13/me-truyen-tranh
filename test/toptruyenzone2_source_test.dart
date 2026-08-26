import 'package:flutter_test/flutter_test.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/toptruyenzone2/toptruyenzone2_source.dart';

import 'support/toptruyenzone2_fixture.dart';

/// Nguồn TopTruyenZone2 — offline trên HTML mẫu; chặng mạng thật ở
/// `toptruyenzone2_live_test.dart` (tag `live`).
void main() {
  group('toptruyenzone2', () {
    late List<Uri> calls;

    setUp(() => calls = <Uri>[]);

    test(
      'liệt kê: id = {slug}/{comicId}, bìa protocol-relative prefix https',
      () async {
        final bk = TopTruyenZone2Backend(
          client: toptruyenzone2Client(calls: calls),
        );

        final list = await bk.fetchManga(const MangaFilter());

        expect(list, hasLength(1));
        expect(list.first.id, 'vu-luyen-dien-phong/1001');
        expect(list.first.title, 'Vũ Luyện Điện Phong');
        expect(
          list.first.coverUrl,
          'https://s01.anhvip.xyz/covers/vu-luyen-dien-phong.jpg',
          reason: 'bìa protocol-relative //s01.anhvip.xyz phải prefix https:',
        );
        expect(list.first.latestChapter, 'Chương 5');
      },
    );

    test('phân trang: từ trang 2 thêm ?page={n}', () async {
      await TopTruyenZone2Backend(
        client: toptruyenzone2Client(calls: calls),
      ).fetchManga(const MangaFilter(), page: 2);

      expect(calls.last.path, '/tim-truyen');
      expect(calls.last.queryParameters['page'], '2');
    });

    test('chi tiết: tên/bìa/mô tả', () async {
      final bk = TopTruyenZone2Backend(
        client: toptruyenzone2Client(calls: calls),
      );

      final m = await bk.fetchMangaDetail('vu-luyen-dien-phong/1001');

      expect(m.title, 'Vũ Luyện Điện Phong');
      expect(
        m.coverUrl,
        'https://s01.anhvip.xyz/covers/vu-luyen-dien-phong.jpg',
        reason: 'bìa từ img.image-comic, protocol-relative prefix https:',
      );
      expect(m.description, contains('Vũ Luyện Điện Phong'));
    });

    test(
      'chương: lọc dòng spam trỏ sang truyện khác và đảo cũ → mới',
      () async {
        final bk = TopTruyenZone2Backend(
          client: toptruyenzone2Client(calls: calls),
        );

        final chapters = await bk.fetchChapters('vu-luyen-dien-phong/1001');

        // Dòng spam (vo-luyen-dinh-phong, data-id 9999, index 0) phải bị loại.
        expect(
          chapters,
          hasLength(2),
          reason: 'dòng spam display:none trỏ sang truyện khác phải bị lọc',
        );
        expect(chapters.map((c) => c.number), ['119', '120']);
        expect(
          chapters.first.id,
          'vu-luyen-dien-phong/chapter-119/1001',
          reason: 'chapterId dựng từ data-chapter + data-id theo cấu trúc site',
        );
        expect(chapters.last.id, 'vu-luyen-dien-phong/chapter-120/1001');
        expect(
          chapters.map((c) => c.id),
          isNot(contains(contains('vo-luyen-dinh-phong'))),
          reason: 'không được lọt chapter của truyện spam khác',
        );
      },
    );

    test(
      'trang đọc: protocol-relative //sNN.anhvip.xyz phải prefix https:',
      () async {
        final bk = TopTruyenZone2Backend(
          client: toptruyenzone2Client(calls: calls),
        );

        final pages = await bk.fetchChapterPages(
          'vu-luyen-dien-phong/chapter-119/1001',
        );

        expect(pages, [
          'https://s12.anhvip.xyz/img/trang/1.webp',
          'https://s12.anhvip.xyz/img/trang/2.webp',
        ]);
        expect(pages.join(), isNot(startsWith('//')));
      },
    );

    test('referer đúng origin toptruyenzone10.com', () {
      expect(
        TopTruyenZone2Backend().referer,
        'https://www.toptruyenzone10.com/',
      );
    });
  });
}

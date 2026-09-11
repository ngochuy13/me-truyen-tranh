import 'package:flutter_test/flutter_test.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/thegioitruyen/thegioitruyen_backend.dart';

import 'support/thegioitruyen_fixture.dart';

/// Nguồn Thế Giới Truyện — offline trên HTML mẫu; chặng mạng thật nên có test
/// live riêng. Bám sát cấu trúc thật đã probe (WordPress tgt-*, search
/// `/ ?s=`, chương mới-trước, ảnh qua proxy nội bộ).
void main() {
  group('thegioitruyen', () {
    late List<Uri> calls;
    setUp(() => calls = <Uri>[]);

    test(
      'liệt kê: tên/bìa/chương mới đọc đúng card, cover resolve 2 host',
      () async {
        final bk = ThegioitruyenBackend(
          client: thegioitruyenClient(calls: calls),
        );

        final list = await bk.fetchManga(const MangaFilter());

        expect(list, hasLength(2));
        expect(list.first.id, 'toi-tro-thanh-me-cua-chien-binh');
        expect(list.first.title, 'Tôi Trở Thành Mẹ Của Chiến Binh');
        expect(
          list.first.coverUrl,
          'https://thegioitruyen.vn/wp-content/uploads/tgt-comics/toi-tro-thanh-me-cua-chien-binh-thumb.webp',
          reason: 'bìa từ src của a.tgt-card-thumb img',
        );
        expect(
          list.first.latestChapter,
          'Chap 121',
          reason: 'từ span.tgt-card-chap',
        );
        // Card 2 dùng data-src + host data.thegioitruyen.vn — resolve nguyên vẹn.
        expect(
          list[1].coverUrl,
          'https://data.thegioitruyen.vn/tgt-comics/hero-killer-thumb.webp',
        );
      },
    );

    test('phân trang: từ trang 2 gọi /truyen/page/2/', () async {
      await ThegioitruyenBackend(
        client: thegioitruyenClient(calls: calls),
      ).fetchManga(const MangaFilter(), page: 2);

      expect(calls.last.path, '/truyen/page/2/');
    });

    test('trang 1 không có hậu tố trang', () async {
      await ThegioitruyenBackend(
        client: thegioitruyenClient(calls: calls),
      ).fetchManga(const MangaFilter(), page: 1);

      expect(calls.last.path, '/truyen/');
    });

    test('chi tiết: tên, bìa, mô tả, trạng thái', () async {
      final bk = ThegioitruyenBackend(
        client: thegioitruyenClient(calls: calls),
      );

      final m = await bk.fetchMangaDetail('toi-tro-thanh-me-cua-chien-binh');

      expect(m.title, 'Tôi Trở Thành Mẹ Của Chiến Binh');
      expect(
        m.coverUrl,
        'https://thegioitruyen.vn/wp-content/uploads/tgt-comics/toi-tro-thanh-me-cua-chien-binh-thumb.webp',
      );
      expect(m.description, contains('manhwa lãng mạn'));
      expect(m.status, 'Đang phát hành', reason: 'từ bảng meta Tình trạng');
    });

    test('chương: liệt kê mới-trước phải đảo về cũ → mới', () async {
      final bk = ThegioitruyenBackend(
        client: thegioitruyenClient(calls: calls),
      );

      final chapters = await bk.fetchChapters(
        'toi-tro-thanh-me-cua-chien-binh',
      );

      expect(chapters.map((c) => c.number), ['1', '2', '3']);
      expect(chapters.first.id, 'toi-tro-thanh-me-cua-chien-binh/chap-1');
      expect(chapters.last.id, 'toi-tro-thanh-me-cua-chien-binh/chap-3');
    });

    test(
      'trang đọc: chỉ lấy ảnh trong tgt-reader-pages, giải mã entity proxy',
      () async {
        final bk = ThegioitruyenBackend(
          client: thegioitruyenClient(calls: calls),
        );

        final pages = await bk.fetchChapterPages(
          'toi-tro-thanh-me-cua-chien-binh/chap-1',
        );

        expect(
          pages,
          hasLength(3),
          reason: 'ảnh mồi ngoài tgt-reader-pages phải bỏ',
        );
        expect(
          pages,
          [
            'https://thegioitruyen.vn/wp-content/plugins/tgt-comic-sync/qq-img-proxy.php?sub=&host=hinhhinh.com&src=12892/toi-tro-thanh-me-cua-chien-binh/0.jpg',
            'https://thegioitruyen.vn/wp-content/plugins/tgt-comic-sync/qq-img-proxy.php?sub=&host=hinhhinh.com&src=12892/toi-tro-thanh-me-cua-chien-binh/1.jpg',
            'https://thegioitruyen.vn/wp-content/plugins/tgt-comic-sync/qq-img-proxy.php?sub=&host=hinhhinh.com&src=12892/toi-tro-thanh-me-cua-chien-binh/2.jpg',
          ],
          reason:
              'src HTML-encoded &#038; phải decode thành & và resolve về origin',
        );
        expect(pages.join(), isNot(contains('decoy')));
      },
    );

    test('search: gọi /?s={kw}, parse wp-block-post, bìa data-src', () async {
      final bk = ThegioitruyenBackend(
        client: thegioitruyenClient(calls: calls),
      );

      final results = await bk.searchManga('cuoi rong');

      expect(calls.single.path, '/');
      expect(calls.single.queryParameters['s'], 'cuoi rong');
      expect(results, hasLength(2));
      expect(results.first.title, 'Cưỡi Rồng');
      expect(
        results.first.coverUrl,
        'https://data.thegioitruyen.vn/tgt-comics/cuoi-rong-thumb.webp',
      );
    });

    test('search phân trang: /page/2/?s={kw}', () async {
      final bk = ThegioitruyenBackend(
        client: thegioitruyenClient(calls: calls),
      );

      await bk.searchManga('dragon', page: 2);

      expect(calls.single.path, '/page/2/');
      expect(calls.single.queryParameters['s'], 'dragon');
    });

    test('referer đúng origin thegioitruyen.vn', () {
      expect(ThegioitruyenBackend().referer, 'https://thegioitruyen.vn/');
    });
  });
}

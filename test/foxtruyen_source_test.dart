import 'package:flutter_test/flutter_test.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/foxtruyen/foxtruyen_source.dart';
import 'package:me_truyen_tranh/services/truyenqq/truyenqq_source.dart';

import 'support/foxtruyen_fixture.dart';

/// Engine TruyenQQBase bên phía nguồn `foxtruyen` — offline trên HTML mẫu; chặng
/// mạng thật ở `foxtruyen_live_test.dart` (tag `live`). Kèm regression cho
/// truyenqq giữ nguyên hành vi khi tách engine tham số hoá.
void main() {
  group('foxtruyen', () {
    late List<Uri> calls;

    setUp(() => calls = <Uri>[]);

    test('liệt kê: tên/bìa/chương mới đọc đúng selector foxtruyen', () async {
      final bk = FoxTruyenBackend(client: foxtruyenClient(calls: calls));

      final list = await bk.fetchManga(const MangaFilter());

      expect(list, hasLength(3));
      expect(list.first.id, 'truyen-1-101');
      expect(
        list.first.title,
        'Truyện 1',
        reason: 'lấy attr title của a.book_name',
      );
      expect(
        list.first.coverUrl,
        'https://cdn.fox/anh/truyen-1.jpg',
        reason: 'bìa từ data-src của img[data-src]',
      );
      expect(list.first.latestChapter, 'Chương 7', reason: 'từ a.fs14.cl99');
    });

    test('phân trang: từ trang 2 thêm /trang-{n}.html (có .html)', () async {
      await FoxTruyenBackend(
        client: foxtruyenClient(calls: calls),
      ).fetchManga(const MangaFilter(), page: 2);

      expect(
        calls.last.path,
        '/truyen-moi-cap-nhat/trang-2.html',
        reason: 'foxtruyen chèn .html — khác truyenqq',
      );
    });

    test('trang 1 không có hậu tố trang', () async {
      await FoxTruyenBackend(
        client: foxtruyenClient(calls: calls),
      ).fetchManga(const MangaFilter(), page: 1);

      expect(calls.last.path, '/truyen-moi-cap-nhat');
    });

    test('chi tiết: tên, bìa data-src, mô tả strip tiền tố Title:', () async {
      final bk = FoxTruyenBackend(client: foxtruyenClient(calls: calls));

      final m = await bk.fetchMangaDetail('bach-luyen-thanh-than');

      expect(m.title, 'Bách Luyện Thành Thần');
      expect(m.coverUrl, 'https://cdn.fox/bia/bach-luyen-thanh-than.jpg');
      expect(
        m.description,
        'Bách Luyện Thành Thần là bộ truyện thử nghiệm.',
        reason: '#fx-syn-text p đã bị strip "Title: "',
      );
    });

    test('chương: liệt kê mới-trước phải đảo về cũ → mới', () async {
      final bk = FoxTruyenBackend(client: foxtruyenClient(calls: calls));

      final chapters = await bk.fetchChapters('bach-luyen-thanh-than');

      expect(chapters.map((c) => c.number), ['1', '2', '3']);
      expect(chapters.first.id, 'bach-luyen-thanh-than/chuong-1');
      expect(chapters.last.id, 'bach-luyen-thanh-than/chuong-3');
    });

    test(
      'trang đọc: chỉ lấy img.lazy trong content_detail, không quét trang',
      () async {
        final bk = FoxTruyenBackend(client: foxtruyenClient(calls: calls));

        final pages = await bk.fetchChapterPages(
          'bach-luyen-thanh-than/chuong-1',
        );

        expect(
          pages,
          hasLength(2),
          reason: 'ảnh img.lazy ngoài content_detail phải bỏ',
        );
        expect(pages, [
          'https://cdn.fox/trang/1.jpg',
          'https://cdn.fox/trang/2.jpg',
        ]);
        expect(pages.join(), isNot(contains('decoy')));
      },
    );

    test(
      'search: GET homepage lấy token rồi POST kèm token + header',
      () async {
        final bodies = <String>[];
        final headers = <Map<String, String>>[];
        final bk = FoxTruyenBackend(
          client: foxtruyenClient(
            calls: calls,
            bodies: bodies,
            requestHeaders: headers,
          ),
        );

        final results = await bk.searchManga('dragon');

        expect(
          calls.first.path,
          '/',
          reason: 'phải GET homepage lấy token trước',
        );
        expect(calls.last.path, '/frontend/search/search');
        expect(
          bodies.last,
          'search=dragon&type=0&token=csrf-token-xyz',
          reason: 'body phải gồm search + type=0 + token CSRF',
        );
        final h = headers.last;
        expect(h['x-requested-with'], 'XMLHttpRequest');
        expect(h['origin'], 'https://foxtruyen2.com');
        expect(h['referer'], 'https://foxtruyen2.com/');
        expect(results, hasLength(1));
        expect(results.first.title, 'Kết quả tìm kiếm 1');
        expect(results.first.coverUrl, 'https://cdn.fox/search/a1.jpg');
      },
    );

    test('referer đúng origin foxtruyen2.com', () {
      expect(FoxTruyenBackend().referer, 'https://foxtruyen2.com/');
    });
  });

  group('truyenqq giữ nguyên hành vi', () {
    test('search KHÔNG gửi token, không GET homepage', () async {
      final calls = <Uri>[];
      final bodies = <String>[];
      final headers = <Map<String, String>>[];
      final bk = TruyenQQBackend(
        client: truyenqqClient(
          calls: calls,
          bodies: bodies,
          requestHeaders: headers,
        ),
      );

      final results = await bk.searchManga('dragon');

      expect(
        bodies.single,
        'search=dragon',
        reason: 'truyenqq searchNeedsToken=false → body chỉ search=kw',
      );
      expect(bodies.single, isNot(contains('token')));
      expect(bodies.single, isNot(contains('type=')));
      expect(headers.single, isNot(contains('x-requested-with')));
      expect(
        calls.single.path,
        '/frontend/search/search',
        reason: 'truyenqq không được GET homepage lấy token',
      );
      expect(results, hasLength(1));
    });

    test('liệt kê vẫn parse với selector mặc định', () async {
      final bk = TruyenQQBackend(client: truyenqqClient(calls: <Uri>[]));

      final list = await bk.fetchManga(const MangaFilter());

      expect(list.single.id, 'qq-truyen-1-101');
      expect(list.single.title, 'QQ Truyện 1');
      expect(list.single.coverUrl, 'https://cdn.qq/anh/qq-1.jpg');
      expect(list.single.latestChapter, 'Chương 5');
    });
  });
}

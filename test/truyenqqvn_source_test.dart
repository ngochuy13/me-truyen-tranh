import 'package:flutter_test/flutter_test.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/truyenqqvn/truyenqqvn_source.dart';

import 'support/truyenqqvn_fixture.dart';

/// Nguồn TruyenQQ.vn — offline trên HTML mẫu; chặng mạng thật ở
/// `truyenqqvn_live_test.dart` (tag `live`).
void main() {
  group('truyenqqvn', () {
    late List<Uri> calls;

    setUp(() => calls = <Uri>[]);

    test(
      'liệt kê: tên/bìa/chương mới và BỎ QUA tham số page (site không phân trang)',
      () async {
        final bk = TruyenQQVnBackend(client: truyenqqvnClient(calls: calls));

        final list = await bk.fetchManga(const MangaFilter(), page: 3);

        expect(
          calls.single.path,
          '/truyen-hot',
          reason: 'site không phân trang → fetchManga luôn gọi /truyen-hot',
        );
        expect(list, hasLength(2));
        expect(list.first.id, 'bac-than-thien-su');
        expect(list.first.title, 'Bắc Thần Thiên Sứ');
        expect(
          list.first.coverUrl,
          'https://s53.cc3t.net/covers/bac-than-thien-su.jpg',
          reason: 'bìa từ img[src] hoặc data-src',
        );
        expect(list.first.latestChapter, 'Chương 80');
      },
    );

    test('search: GET /tim-kiem?s={kw}, parse khối div.info h3', () async {
      final bk = TruyenQQVnBackend(client: truyenqqvnClient(calls: calls));

      final results = await bk.searchManga('dai chien');

      expect(calls.single.path, '/tim-kiem');
      expect(calls.single.queryParameters['s'], 'dai chien');
      expect(results, hasLength(1));
      expect(results.single.title, 'Đại Chiến Đấu La');
      expect(
        results.single.coverUrl,
        'https://s53.cc3t.net/covers/dai-chien-dau-la.jpg',
        reason: 'search parse bìa từ div.cover img',
      );
    });

    test('chi tiết: tên/bìa/mô tả từ selector itemprop', () async {
      final bk = TruyenQQVnBackend(client: truyenqqvnClient(calls: calls));

      final m = await bk.fetchMangaDetail('bac-than-thien-su');

      expect(m.id, 'bac-than-thien-su');
      expect(m.title, 'Bắc Thần Thiên Sứ');
      expect(
        m.coverUrl,
        'https://s53.cc3t.net/covers/bac-than-thien-su.jpg',
        reason: 'bìa từ img[itemprop=image]',
      );
      expect(m.description, contains('Bắc Thần Thiên Sứ'));
    });

    test('chương: href /{slug}/chapter-{N}, đảo cũ → mới', () async {
      final bk = TruyenQQVnBackend(client: truyenqqvnClient(calls: calls));

      final chapters = await bk.fetchChapters('bac-than-thien-su');

      expect(chapters.map((c) => c.number), ['9', '10']);
      expect(chapters.first.id, 'bac-than-thien-su/chapter-9');
      expect(chapters.last.id, 'bac-than-thien-su/chapter-10');
      expect(chapters.first.title, 'Chương 9');
    });

    test(
      'trang đọc: lấy data-src (bỏ placeholder) và scope đúng reading-content',
      () async {
        final bk = TruyenQQVnBackend(client: truyenqqvnClient(calls: calls));

        final pages = await bk.fetchChapterPages(
          'bac-than-thien-su/chapter-10',
        );

        expect(pages, hasLength(3));
        expect(
          pages,
          [
            'https://s53.cc3t.net/chapters/bac-than-thien-su/10/1.jpg',
            'https://s53.cc3t.net/chapters/bac-than-thien-su/10/2.jpg',
            'https://s53.cc3t.net/chapters/bac-than-thien-su/10/3.jpg',
          ],
          reason:
              'bỏ placeholder src (placeholder.jpg/loading.svg), đọc data-src',
        );
        expect(pages.join(), isNot(contains('decoy')));
        expect(pages.join(), isNot(contains('placeholder.jpg')));
        expect(pages.join(), isNot(contains('loading.svg')));
      },
    );

    test('referer đúng origin truyenqq.com.vn', () {
      expect(TruyenQQVnBackend().referer, 'https://truyenqq.com.vn/');
    });
  });
}

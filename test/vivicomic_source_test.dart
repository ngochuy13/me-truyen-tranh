import 'package:flutter_test/flutter_test.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/vivicomic/vivicomic_source.dart';

import 'support/vivicomic_fixture.dart';

/// Nguồn ViviComic — offline trên HTML mẫu; chặng mạng thật ở
/// `vivicomic_live_test.dart` (tag `live`).
void main() {
  group('vivicomic', () {
    late List<Uri> calls;

    setUp(() => calls = <Uri>[]);

    test('liệt kê: tên/bìa data-src/chương mới đọc đúng selector', () async {
      final bk = ViviComicBackend(client: vivicomicClient(calls: calls));

      final list = await bk.fetchManga(const MangaFilter());

      expect(list, hasLength(2));
      expect(list.first.id, 'toi-cuong-hoc-ba');
      expect(list.first.title, 'Tôi Cường Học Bá');
      expect(
        list.first.coverUrl,
        'https://cdn.vivicomic.com/covers/toi-cuong-hoc-ba.jpg',
        reason: 'bìa từ data-src của img.comic-thumb-img',
      );
      expect(list.first.latestChapter, 'Chap 12');
      // Bìa có src trực tiếp cũng phải đọc được.
      expect(
        list.last.coverUrl,
        'https://cdn.vivicomic.com/covers/cau-be-rong.jpg',
      );
    });

    test('phân trang: từ trang 2 thêm ?page={n}', () async {
      await ViviComicBackend(
        client: vivicomicClient(calls: calls),
      ).fetchManga(const MangaFilter(), page: 2);

      expect(calls.last.path, '/danh-sach-truyen');
      expect(calls.last.queryParameters['page'], '2');
    });

    test('chi tiết: tên/bìa data-src/mô tả', () async {
      final bk = ViviComicBackend(client: vivicomicClient(calls: calls));

      final m = await bk.fetchMangaDetail('toi-cuong-hoc-ba');

      expect(m.title, 'Tôi Cường Học Bá');
      expect(
        m.coverUrl,
        'https://cdn.vivicomic.com/covers/toi-cuong-hoc-ba.jpg',
        reason: 'bìa từ data-src của img.comic-cover-img',
      );
      expect(m.description, contains('Tôi Cường Học Bá'));
    });

    test('chương: giữ id thập phân nguyên vẹn và đảo cũ → mới', () async {
      final bk = ViviComicBackend(client: vivicomicClient(calls: calls));

      final chapters = await bk.fetchChapters('toi-cuong-hoc-ba');

      // 12, 1.10, 1.2, 1 (mới-trước) → cũ → mới: 1, 1.2, 1.10, 12.
      expect(chapters.map((c) => c.number), ['1', '1.2', '1.10', '12']);
      expect(
        chapters.first.id,
        'toi-cuong-hoc-ba-chap-1',
        reason: 'id là path sau host, không nằm dưới /truyen-tranh/',
      );
      expect(chapters[1].id, 'toi-cuong-hoc-ba-chap-1.2');
      expect(
        chapters[1].number,
        '1.2',
        reason: 'phần thập phân phải giữ nguyên',
      );
      expect(chapters[2].number, '1.10', reason: 'không nuốt .0 của 1.10');
      expect(chapters.last.id, 'toi-cuong-hoc-ba-chap-12');
    });

    test('trang đọc: chỉ lấy img.reader-img trong reader-content', () async {
      final bk = ViviComicBackend(client: vivicomicClient(calls: calls));

      final pages = await bk.fetchChapterPages('toi-cuong-hoc-ba-chap-1.2');

      expect(pages, hasLength(3));
      expect(pages, [
        'https://cdn.vivicomic.com/img2/toi-cuong-hoc-ba/1.2/page_0.jpg',
        'https://cdn.vivicomic.com/img2/toi-cuong-hoc-ba/1.2/page_1.jpg',
        'https://cdn.vivicomic.com/img2/toi-cuong-hoc-ba/1.2/page_2.jpg',
      ]);
      expect(pages.join(), isNot(contains('decoy')));
    });

    test('không cần referer (CDN không chặn hotlink)', () {
      expect(ViviComicBackend().referer, isNull);
    });
  });
}

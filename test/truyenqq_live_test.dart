import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/source/manga_source.dart';
import 'package:me_truyen_tranh/services/truyenqq/truyenqq_source.dart';

void main() {
  final bk = TruyenQQBackend();

  test('registry has truyenqq and default is truyenqq', () {
    expect(SourceRegistry.byId('truyenqq').label, 'TruyenQQ');
    expect(SourceRegistry.fallback.id, 'truyenqq');
  });

  test(
    'live: fetch list, detail, chapters, pages',
    () async {
      final list = await bk
          .fetchManga(const MangaFilter())
          .timeout(const Duration(seconds: 30));
      expect(list, isNotEmpty, reason: 'list rỗng');
      final first = list.first;
      expect(first.id, isNotEmpty);
      expect(first.title, isNotEmpty);
      expect(first.coverUrl, startsWith('http'));

      final detail = await bk
          .fetchMangaDetail(first.id)
          .timeout(const Duration(seconds: 30));
      expect(detail.title, isNotEmpty);

      final chapters = await bk
          .fetchChapters(first.id)
          .timeout(const Duration(seconds: 30));
      expect(chapters, isNotEmpty, reason: 'chương rỗng');
      final ch = chapters.first;
      expect(ch.id, isNotEmpty);

      final pages = await bk
          .fetchChapterPages(ch.id)
          .timeout(const Duration(seconds: 30));
      expect(pages, isNotEmpty, reason: 'trang rỗng');
      expect(pages.first, startsWith('http'));
    },
    timeout: const Timeout(Duration(seconds: 90)),
    tags: ['live'],
  );

  test(
    'live: search',
    () async {
      final r = await bk
          .searchManga('dragon')
          .timeout(const Duration(seconds: 30));
      expect(r, isNotEmpty);
    },
    timeout: const Timeout(Duration(seconds: 60)),
    tags: ['live'],
  );
}

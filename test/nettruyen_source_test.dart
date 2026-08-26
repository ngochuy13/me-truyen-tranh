import 'package:flutter_test/flutter_test.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/download/download_manager.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/nettruyen/nettruyen_ar_source.dart';
import 'package:me_truyen_tranh/services/nettruyen/nettruyen_gg_source.dart';
import 'package:me_truyen_tranh/services/truyenqq/truyenqq_source.dart';

import 'support/manga_api_fixture.dart';
import 'support/nettruyen_fixture.dart';

/// Engine NetTruyen — hai nguồn `nettruyengg`/`nettruyenar` dùng chung parse.
/// Mọi thứ ở đây chạy offline trên HTML/JSON cắt từ cấu trúc thật; phần gọi
/// mạng nằm ở `nettruyen_live_test.dart` (tag `live`).
void main() {
  useCleanSourceState();

  group('nettruyengg', () {
    late List<Uri> calls;
    late NetTruyenGgBackend bk;

    setUp(() {
      calls = <Uri>[];
      bk = NetTruyenGgBackend(client: netTruyenClient(calls: calls));
    });

    test('N1: danh sách đọc từ /trang-chu, không phải /', () async {
      final list = await bk.fetchManga(const MangaFilter());

      expect(
        calls.single.path,
        '/trang-chu',
        reason: '/ là landing SEO 0 link',
      );
      expect(list, hasLength(3));
      expect(list.first.title, 'Truyện 1');
      expect(list.first.id, 'truyen-1-101');
      expect(list.first.latestChapter, 'Chương 7');
    });

    test('N2: bìa lấy data-original, không lấy placeholder ở src', () async {
      final list = await bk.fetchManga(const MangaFilter());

      expect(list.first.coverUrl, 'https://cdn.test/anh/truyen-1.jpg');
      expect(
        list.map((m) => m.coverUrl).join(),
        isNot(contains('thumb-default')),
      );
    });

    test('N3: chi tiết ra tên, bìa và mô tả', () async {
      final m = await bk.fetchMangaDetail('bach-luyen-thanh-than');

      expect(m.title, 'Bách Luyện Thành Thần');
      expect(m.coverUrl, 'https://cdn.test/bia/bach-luyen-thanh-than.jpg');
      expect(m.description, 'Mô tả truyện thử.');
    });

    test('N4: 1325 chương từ API, đảo về cũ → mới', () async {
      final chapters = await bk.fetchChapters('bach-luyen-thanh-than');

      expect(chapters, hasLength(1325), reason: 'DOM chỉ có 20 — phải gọi API');
      expect(chapters.first.number, '1');
      expect(chapters.last.number, '1325');
      expect(
        calls.map((u) => u.toString()),
        contains(contains('ChapterList?slug=bach-luyen-thanh-than')),
      );
    });

    test('N5: URL chương dựng từ chapter_num, không từ chapter_slug', () async {
      final chapters = await bk.fetchChapters('bach-luyen-thanh-than');

      expect(chapters.first.id, 'bach-luyen-thanh-than/chuong-1');
      expect(chapters.last.id, 'bach-luyen-thanh-than/chuong-1325');
      expect(
        chapters.map((c) => c.id).join(),
        isNot(contains('/chapter-')),
        reason: 'API trả chapter_slug không nhất quán, site chỉ chắc chuong-',
      );
    });

    test('N6: tìm kiếm gọi /tim-truyen?keyword=', () async {
      await bk.searchManga('bách luyện');

      expect(calls.single.path, '/tim-truyen');
      expect(calls.single.queryParameters['keyword'], 'bách luyện');
    });

    /// Blocker Tick N2: API chương trả 500 nhưng trang chi tiết vẫn hợp lệ.
    /// Trước kia `_chaptersFromApi` nuốt mọi lỗi rồi rơi xuống DOM — truyện
    /// 1325 chương im lặng hiện 20. Giờ phải **ném** chứ không cụt danh sách.
    test(
      'N12: API chương trả 500 phải ném ApiException, không về 20 mục DOM',
      () async {
        final bk = NetTruyenGgBackend(
          client: netTruyenClient(calls: <Uri>[], chapterListStatus: 500),
        );

        await expectLater(
          bk.fetchChapters('bach-luyen-thanh-than'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500),
          ),
        );
      },
    );

    /// Mặt còn lại của N12: sau khi bỏ `catch` nuốt lỗi, nhánh DOM chỉ còn
    /// đúng một lối vào là API trả `data` rỗng. Không có test này thì
    /// `domChapters` là code không ai chạy, và lần tới ai đó xoá nhánh fallback
    /// cũng không có gì đỏ.
    test('N13: API trả danh sách rỗng thì mới rơi xuống DOM', () async {
      final bk = NetTruyenGgBackend(
        client: netTruyenClient(calls: <Uri>[], chapters: 0),
      );

      final chapters = await bk.fetchChapters('bach-luyen-thanh-than');

      expect(chapters, hasLength(20), reason: '#nt_listchapter render 20 mục');
      expect(chapters.first.title, 'Chương 1', reason: 'vẫn phải cũ → mới');
      expect(chapters.first.id, 'bach-luyen-thanh-than/chuong-1');
    });
  });

  group('ảnh trang', () {
    /// Bẫy đã bắt được ngoài đời: `div.page-chapter img` không còn tồn tại,
    /// code cũ rơi xuống JSON-LD (3 URL) và tải 3/19 trang mà không báo lỗi.
    test(
      'N7: HTML có cả JSON-LD 3 ảnh lẫn 19 ảnh thật -> phải ra 19',
      () async {
        final calls = <Uri>[];
        final bk = NetTruyenGgBackend(
          client: netTruyenClient(calls: calls, pageImages: 19, jsonLd: true),
        );

        final pages = await bk.fetchChapterPages('slug/chuong-1295');

        expect(pages, hasLength(19));
        expect(pages.first, 'https://cdn.test/trang/1.jpg');
        expect(
          pages.join(),
          isNot(contains('/ld/')),
          reason:
              'JSON-LD chỉ có 3 URL — lấy nhầm là mất 16 trang trong im lặng',
        );
      },
    );

    test('N8: không đọc được ảnh nào thì ném, không trả rỗng', () async {
      final bk = NetTruyenGgBackend(
        client: netTruyenClient(calls: <Uri>[], pageImages: 0),
      );

      await expectLater(
        bk.fetchChapterPages('slug/chuong-1'),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('nettruyenar', () {
    test('N9: comicId rút từ gOpts và đi kèm mọi lời gọi API chương', () async {
      final calls = <Uri>[];
      final bk = NetTruyenArBackend(client: netTruyenClient(calls: calls));

      final chapters = await bk.fetchChapters('bach-luyen-thanh-than-1099');

      final api = calls.firstWhere((u) => u.path.contains('ChapterList'));
      expect(api.queryParameters['comicId'], '1099');
      expect(api.queryParameters['slug'], 'bach-luyen-thanh-than');
      expect(chapters, hasLength(1325));
      expect(chapters.first.id, 'bach-luyen-thanh-than/chapter-1/900001');
    });

    /// Thiếu `comicId` thì API trả 302 chứ không phải JSON: cứ gọi là danh
    /// sách rơi xuống DOM 20 mục, truyện 1325 chương hiện 20 mà không ai biết.
    test('N10: trang chi tiết không có gOpts -> ném, không im lặng', () async {
      final bk = NetTruyenArBackend(
        client: netTruyenClient(calls: <Uri>[], gOpts: false),
      );

      await expectLater(
        bk.fetchChapters('bach-luyen-thanh-than-1099'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('comicId'),
          ),
        ),
      );
    });
  });

  /// Referer sai origin là CDN trả 403 và ảnh chỉ im lặng không hiện. Chéo
  /// nguồn cũng bị chặn (gg → ar), nên hai nguồn không được dùng chung một giá
  /// trị. `source_registry_test.dart` (A6) gác thêm phần khớp host trong catalog.
  test('N11: mỗi nguồn gửi Referer đúng origin của nó', () {
    final api = MangaApi(
      backends: {
        fallbackId: TruyenQQBackend(client: noNetworkClient()),
        'nettruyengg': NetTruyenGgBackend(client: noNetworkClient()),
        'nettruyenar': NetTruyenArBackend(client: noNetworkClient()),
      },
    );

    api.restoreSource('nettruyengg');
    expect(downloadImageHeaders(), {'Referer': 'https://nettruyen.gg/'});

    api.restoreSource('nettruyenar');
    expect(downloadImageHeaders(), {'Referer': 'https://nettruyenar.com/'});
  });
}

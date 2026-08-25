import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/download/download_manager.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/mangadex/mangadex_source.dart';
import 'package:me_truyen_tranh/services/source/image_headers.dart';
import 'package:me_truyen_tranh/services/truyenqq/truyenqq_source.dart';

import 'support/manga_api_fixture.dart';

/// `MangaApi` là chỗ duy nhất biết nguồn nào đang chạy và ngôn ngữ nào đang
/// chọn, nên cũng là chỗ duy nhất hai thứ dưới đây có thể hỏng lặng lẽ:
/// - referer ảnh không tới `ImageHeaders` -> CDN trả 403, ảnh trắng, không log;
/// - `setLang` không tới một backend -> đổi ngôn ngữ xong mở nguồn khác vẫn ra
///   ngôn ngữ cũ.
///
/// Phần "nguồn nào có backend, dựng lúc nào" nằm ở `manga_api_backend_test.dart`.
void main() {
  useCleanSourceState();

  group('referer ảnh theo nguồn', () {
    test(
      'A1: nguồn có referer -> ImageHeaders nhận đúng ngay từ constructor',
      () {
        final api = MangaApi(
          backends: {
            'truyenqq': TruyenQQBackend(mirrors: const ['https://x.test']),
          },
        );

        expect(api.imageReferer, 'https://x.test/');
        expect(ImageHeaders.instance.referer.value, 'https://x.test/');
      },
    );

    test('A2: MangaDex không cần referer -> không gửi header nào', () {
      final api = MangaApi(
        backends: {
          'truyenqq': TruyenQQBackend(client: noNetworkClient()),
          'mangadex': MangadexBackend(client: noNetworkClient()),
        },
      )..restoreSource('mangadex');

      expect(api.imageReferer, isNull);
      expect(ImageHeaders.instance.referer.value, isNull);
      expect(downloadImageHeaders(), isEmpty);
    });

    test('A3: đổi nguồn thì referer đi theo nguồn mới (kể cả về null)', () {
      final api = MangaApi(
        backends: {
          fallbackId: FakeBackend(referer: 'https://a.test/'),
          otherSource.id: FakeBackend(),
        },
      );
      expect(ImageHeaders.instance.referer.value, 'https://a.test/');

      api.restoreSource(otherSource.id);

      expect(api.imageReferer, isNull);
      expect(ImageHeaders.instance.referer.value, isNull);
    });
  });

  group('ngôn ngữ', () {
    test(
      'B1: setLang tới mọi backend đã dựng, kể cả nguồn không được chọn',
      () {
        final selected = FakeBackend();
        final unselected = FakeBackend();
        MangaApi(
          backends: {fallbackId: selected, otherSource.id: unselected},
        ).setLang(MangaLang.en);

        expect(selected.langCalls, [MangaLang.en]);
        expect(unselected.langCalls, [MangaLang.en]);
      },
    );

    /// Cả ba cache đều khoá theo `sourceId:id`, **không** có ngôn ngữ — không
    /// xoá thì trong vòng TTL vẫn trả dữ liệu của ngôn ngữ cũ. Đếm cả ba vì thu
    /// hẹp `_invalidateCaches()` xuống riêng cache chương là hỏng lặng lẽ hai
    /// cache còn lại (mô tả/thống kê đứng lại ở ngôn ngữ trước).
    test(
      'B2: đổi ngôn ngữ xoá cả ba cache, giữ nguyên khi lang không đổi',
      () async {
        final backend = FakeBackend();
        final api = MangaApi(backends: {fallbackId: backend});

        Future<void> warm() async {
          await api.fetchChapters('m1');
          await api.fetchMangaDetail('m1');
          await api.fetchStats('m1');
        }

        void expectFetched(int n, String reason) => expect(
          backend.fetchCounts,
          (chapters: n, detail: n, stats: n),
          reason: reason,
        );

        await warm();
        await warm();
        expectFetched(1, 'lần hai phải lấy từ cache');

        api.setLang(MangaLang.en);
        await warm();
        expectFetched(2, 'đổi ngôn ngữ phải nạp lại cả ba cache');

        api.setLang(MangaLang.en);
        await warm();
        expectFetched(2, 'gọi lại cùng ngôn ngữ thì không được xoá cache');
      },
    );

    test('B3: MangadexBackend.setLang đổi ngôn ngữ thật trong query', () async {
      final urls = <Uri>[];
      final backend = MangadexBackend(
        client: MockClient((req) async {
          urls.add(req.url);
          return http.Response.bytes(utf8.encode('{"data":[]}'), 200);
        }),
      )..setLang(MangaLang.en);

      await backend.fetchChapters('manga-1');
      await backend.searchManga('naruto');

      expect(Uri.decodeFull('${urls[0]}'), contains('translatedLanguage[]=en'));
      expect(
        Uri.decodeFull('${urls[1]}'),
        contains('availableTranslatedLanguage[]=en'),
      );
    });

    /// Kịch bản thật: đổi ngôn ngữ sang EN **rồi mới** chuyển nguồn. Backend
    /// nguồn mới dựng sau lời gọi `setLang` nên không nằm trong vòng lặp của
    /// [MangaApi.setLang]; chỉ `make()..setLang(_lang)` lúc dựng cứu được nó.
    /// Mất dòng đó là nhận danh sách chương tiếng Việt mà không báo gì.
    test('B4: nguồn dựng sau khi đổi ngôn ngữ vẫn nhận đúng ngôn ngữ', () {
      final lateBackend = FakeBackend();
      final api = MangaApi.withFactories({
        fallbackId: FakeBackend.new,
        otherSource.id: () => lateBackend,
      });

      api.setLang(MangaLang.en);
      expect(lateBackend.langCalls, isEmpty, reason: 'chưa dựng thì chưa nhận');

      api.restoreSource(otherSource.id);

      expect(lateBackend.langCalls, [MangaLang.en]);
    });
  });
}

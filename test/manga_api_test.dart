import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/services/download/download_manager.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/mangadex/mangadex_source.dart';
import 'package:me_truyen_tranh/services/source/image_headers.dart';
import 'package:me_truyen_tranh/services/source/manga_source.dart';
import 'package:me_truyen_tranh/services/source/source_backend.dart';
import 'package:me_truyen_tranh/services/truyenqq/truyenqq_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Backend giả: ghi lại lời gọi `setLang`, referer cấu hình được. Không chạm
/// mạng — mọi phương thức dữ liệu đều không được gọi trong các test này.
class _FakeBackend extends SourceBackend {
  _FakeBackend({this.referer});

  @override
  final String? referer;

  /// Mọi lời gọi `setLang` theo thứ tự nhận được.
  final List<MangaLang> langCalls = <MangaLang>[];

  @override
  void setLang(MangaLang lang) => langCalls.add(lang);

  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) =>
      throw UnimplementedError();

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) =>
      throw UnimplementedError();

  @override
  Future<Manga> fetchMangaDetail(String id) => throw UnimplementedError();

  @override
  Future<(int, double)> fetchStats(String id) => throw UnimplementedError();

  /// Số lần thực sự chạm backend — soi cache của `MangaApi` từ bên ngoài.
  int fetchChaptersCount = 0;

  @override
  Future<List<Chapter>> fetchChapters(String id) async {
    fetchChaptersCount++;
    return const <Chapter>[];
  }

  @override
  Future<List<String>> fetchChapterPages(String chapterId) =>
      throw UnimplementedError();
}

/// `MangaApi` là chỗ duy nhất biết nguồn nào đang chạy, nên cũng là chỗ duy
/// nhất ba thứ dưới đây có thể hỏng lặng lẽ:
/// - referer ảnh không tới `ImageHeaders` -> CDN trả 403, ảnh trắng, không log;
/// - `setLang` không tới backend chưa được chọn -> đổi ngôn ngữ xong mở nguồn
///   khác vẫn ra ngôn ngữ cũ;
/// - nguồn thiếu backend -> lùi ngầm sang nguồn khác, UI hiện sai tên nguồn.
void main() {
  // `switchSource` ghi lựa chọn xuống shared_preferences — cần binding + kho
  // giả, nếu không test đỏ vì thiếu binding chứ không vì hành vi.
  TestWidgetsFlutterBinding.ensureInitialized();

  final fallbackId = SourceRegistry.fallback.id;
  final otherSource = SourceRegistry.supported.firstWhere(
    (s) => s.id != fallbackId,
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // `ImageHeaders` là singleton toàn app — không dọn thì test này rò referer
    // sang test khác.
    ImageHeaders.instance.referer.value = null;
  });
  tearDown(() => ImageHeaders.instance.referer.value = null);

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
          'truyenqq': TruyenQQBackend(client: _noNetworkClient()),
          'mangadex': MangadexBackend(client: _noNetworkClient()),
        },
      )..restoreSource('mangadex');

      expect(api.imageReferer, isNull);
      expect(ImageHeaders.instance.referer.value, isNull);
      expect(downloadImageHeaders(), isEmpty);
    });

    test('A3: đổi nguồn thì referer đi theo nguồn mới (kể cả về null)', () {
      final api = MangaApi(
        backends: {
          fallbackId: _FakeBackend(referer: 'https://a.test/'),
          otherSource.id: _FakeBackend(),
        },
      );
      expect(ImageHeaders.instance.referer.value, 'https://a.test/');

      api.restoreSource(otherSource.id);

      expect(api.imageReferer, isNull);
      expect(ImageHeaders.instance.referer.value, isNull);
    });
  });

  group('ngôn ngữ', () {
    test('B1: setLang tới mọi backend, kể cả nguồn không được chọn', () {
      final selected = _FakeBackend();
      final unselected = _FakeBackend();
      MangaApi(
        backends: {fallbackId: selected, otherSource.id: unselected},
      ).setLang(MangaLang.en);

      expect(selected.langCalls, [MangaLang.en]);
      expect(unselected.langCalls, [MangaLang.en]);
    });

    test(
      'B2: đổi ngôn ngữ xoá cache chương, giữ nguyên khi lang không đổi',
      () async {
        final backend = _FakeBackend();
        final api = MangaApi(backends: {fallbackId: backend});

        await api.fetchChapters('m1');
        await api.fetchChapters('m1');
        expect(
          backend.fetchChaptersCount,
          1,
          reason: 'lần hai phải lấy từ cache',
        );

        // Key cache chỉ gồm `sourceId:id`, không có ngôn ngữ — không xoá thì
        // trong vòng TTL vẫn trả danh sách chương của ngôn ngữ cũ.
        api.setLang(MangaLang.en);
        await api.fetchChapters('m1');
        expect(
          backend.fetchChaptersCount,
          2,
          reason: 'đổi ngôn ngữ phải nạp lại',
        );

        api.setLang(MangaLang.en);
        await api.fetchChapters('m1');
        expect(
          backend.fetchChaptersCount,
          2,
          reason: 'gọi lại cùng ngôn ngữ thì không được xoá cache',
        );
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
  });

  group('dựng backend', () {
    test('D1: chỉ dựng backend của nguồn được mở, mỗi nguồn một lần', () {
      // Mỗi backend ôm một `http.Client` sống suốt đời app; bảng đăng ký sắp
      // lên hàng chục nguồn nên dựng sẵn cả bảng là trả giá cho nguồn không ai
      // mở.
      final api = MangaApi();
      expect(api.builtBackendIds, {fallbackId});

      api.restoreSource(otherSource.id);
      api.restoreSource(fallbackId);
      api.restoreSource(otherSource.id);

      expect(api.builtBackendIds, {fallbackId, otherSource.id});
    });
  });

  group('nguồn thiếu backend', () {
    test('C1: báo lỗi có tên nguồn, không "Null check operator"', () async {
      final api = MangaApi(backends: {fallbackId: _FakeBackend()});

      await expectLater(
        api.switchSource(otherSource),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains(otherSource.id),
          ),
        ),
      );
    });
  });
}

/// Client cho backend chỉ được hỏi `referer` — chạm mạng là test sai chỗ.
MockClient _noNetworkClient() => MockClient(
  (req) async => throw StateError('không được gọi mạng: ${req.url}'),
);

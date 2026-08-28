import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/pages/home_page.dart';
import 'package:me_truyen_tranh/pages/plugins_page.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/source/manga_source.dart';
import 'package:me_truyen_tranh/services/source/source_backend.dart';
import 'package:me_truyen_tranh/theme/app_theme.dart';

/// Backend mà mỗi lần `fetchManga` ném một ngoại lệ thật (không phải HTTP
/// 4xx/5xx) — mô phỏng "không kết nối được host".
class _DownBackend extends SourceBackend {
  @override
  String? get referer => null;
  @override
  void setLang(MangaLang lang) {}
  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    throw Exception('connection refused');
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    throw Exception('connection refused');
  }

  @override
  Future<Manga> fetchMangaDetail(String id) async {
    throw Exception('connection refused');
  }

  @override
  Future<(int, double)> fetchStats(String id) async {
    throw Exception('connection refused');
  }

  @override
  Future<List<Chapter>> fetchChapters(String id) async {
    throw Exception('connection refused');
  }

  @override
  Future<List<String>> fetchChapterPages(String chapterId) async {
    throw Exception('connection refused');
  }
}

/// Backend trả về danh sách rỗng (khoẻ mạnh: có phản hồi).
class _EmptyOkBackend extends SourceBackend {
  @override
  String? get referer => null;
  @override
  void setLang(MangaLang lang) {}
  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async =>
      const [];

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async =>
      const [];

  @override
  Future<Manga> fetchMangaDetail(String id) async => Manga(id: id, title: id);
  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);
  @override
  Future<List<Chapter>> fetchChapters(String id) async => const [];
  @override
  Future<List<String>> fetchChapterPages(String chapterId) async => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final fallback = SourceRegistry.fallback;
  final second = SourceRegistry.supported.firstWhere(
    (s) => s.id != fallback.id,
  );

  MangaApi apiWith(Function() make) => MangaApi(
    backends: {fallback.id: make()},
  );

  group('sourceHealthy', () {
    test('request lỗi kết nối (không phải HTTP) → healthy=false', () async {
      final api = apiWith(() => _DownBackend());
      expect(api.sourceHealthy.value, isTrue, reason: 'khởi tạo mặc định khoẻ');
      await expectLater(api.fetchManga(const MangaFilter()), throwsException);
      expect(api.sourceHealthy.value, isFalse);
    });

    test('request thành công → healthy=true', () async {
      final api = apiWith(() => _EmptyOkBackend());
      await api.fetchManga(const MangaFilter());
      expect(api.sourceHealthy.value, isTrue);
    });

    test('lỗi HTTP có statusCode → host còn sống, healthy=true', () async {
      final api = MangaApi(
        backends: {
          fallback.id: _HttpErrorBackend(),
        },
      );
      await expectLater(api.fetchManga(const MangaFilter()), throwsException);
      expect(api.sourceHealthy.value, isTrue);
    });
  });

  group('Home badge', () {
    testWidgets('nguồn khoẻ → không hiện badge lỗi', (t) async {
      await t.pumpWidget(_home(apiWith(() => _EmptyOkBackend())));
      await t.pump();
      expect(find.byIcon(Icons.cloud_off_outlined), findsNothing);
    });

    testWidgets('nguồn lỗi → hiện badge cloud_off trên header', (t) async {
      // Backend ném lỗi kết nối khi Home nạp feed → `healthy` phải về false và
      // header hiện badge cloud_off. (Home cũng hiện ErrorView có icon riêng,
      // nên phải tìm đúng IconButton của badge chứ không tìm theo icon chung.)
      await t.pumpWidget(_home(apiWith(() => _DownBackend())));
      await t.pumpAndSettle();
      expect(_headerBadge, findsOneWidget);
    });

    testWidgets('bấm badge lỗi là thử lại load', (t) async {
      var calls = 0;
      final api = MangaApi(
        backends: {
          fallback.id: _CountingDownBackend(() => calls++),
        },
      );
      await t.pumpWidget(_home(api));
      await t.pumpAndSettle();
      expect(_headerBadge, findsOneWidget);
      await t.tap(_headerBadge, warnIfMissed: false);
      await t.pumpAndSettle();
      expect(calls, greaterThanOrEqualTo(2));
    });
  });

  group('Plugins badge', () {
    testWidgets('hiện badge khả năng cho nguồn đa năng', (t) async {
      final api = MangaApi(
        backends: {
          fallback.id: _EmptyOkBackend(),
          second.id: _EmptyOkBackend(),
        },
      );
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: PluginsPage(api: api)),
        ),
      );
      await t.pump();
      // Nguồn bulk-capability nếu nằm trong supported: tile của nó phải hiện
      // badge icon tương ứng (không phụ thuộc thứ tự nguồn — gom theo icon).
      final langCaps = SourceRegistry.supported.where(
        (s) => s.capabilities.lang,
      );
      if (langCaps.isNotEmpty) {
        expect(find.byIcon(Icons.language_outlined), findsWidgets);
      }
      final authorCaps = SourceRegistry.supported.where(
        (s) => s.capabilities.authorBrowse,
      );
      if (authorCaps.isNotEmpty) {
        expect(find.byIcon(Icons.person_search_outlined), findsWidgets);
      }
    });
  });
}

Widget _home(MangaApi api) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(body: HomePage(api: api)),
  );
}

/// Finder cho badge trạng thái nguồn trên header Home — đánh dấu riêng để khỏi
/// lẫn với icon cloud_off của ErrorView (nơi khác cũng dùng cùng glyph).
final Finder _headerBadge = find.byKey(const ValueKey('source-health-badge'));

class _HttpErrorBackend extends SourceBackend {
  @override
  String? get referer => null;
  @override
  void setLang(MangaLang lang) {}
  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    throw ApiException('Máy chủ trả về lỗi 500.', statusCode: 500);
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async =>
      const [];
  @override
  Future<Manga> fetchMangaDetail(String id) async => Manga(id: id, title: id);
  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);
  @override
  Future<List<Chapter>> fetchChapters(String id) async => const [];
  @override
  Future<List<String>> fetchChapterPages(String chapterId) async => const [];
}

/// Như [_DownBackend] nhưng đếm mỗi lần `fetchManga` được gọi.
class _CountingDownBackend extends SourceBackend {
  final void Function() onFetch;
  _CountingDownBackend(this.onFetch);
  @override
  String? get referer => null;
  @override
  void setLang(MangaLang lang) {}
  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    onFetch();
    throw Exception('connection refused');
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async =>
      const [];
  @override
  Future<Manga> fetchMangaDetail(String id) async => Manga(id: id, title: id);
  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);
  @override
  Future<List<Chapter>> fetchChapters(String id) async => const [];
  @override
  Future<List<String>> fetchChapterPages(String chapterId) async => const [];
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/pages/search_page.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/source/manga_source.dart';
import 'package:me_truyen_tranh/services/storage/search_history_store.dart';
import 'package:me_truyen_tranh/services/source/source_backend.dart';

/// Key nguồn đang chọn lúc khởi tạo — `MangaApi` assert phải có backend này.
final String _activeId = SourceRegistry.fallback.id;

MangaApi _api(_FakeBackend b) => MangaApi(backends: {_activeId: b});

/// Backend giả điều khiển được: đếm số lần gõ chữ chạm mạng (soi debounce),
/// trả kết quả theo từ khoá, và cấu hình `supportsSort` để so "Đọc nhiều".
class _FakeBackend extends SourceBackend {
  _FakeBackend({this.supportsSort = false});

  @override
  bool supportsSort;

  int searchHits = 0;

  @override
  String? get referer => null;

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    searchHits++;
    if (keyword == 'Naruto') {
      return [Manga(id: 'n', title: 'Naruto')];
    }
    return const [];
  }

  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async =>
      [Manga(id: 'hot-1', title: 'Truyện hot')];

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

  testWidgets('debounce: gõ liên tục trong 350ms chỉ chạm mạng một lần', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final backend = _FakeBackend();
    await tester.pumpWidget(
      MaterialApp(
        home: SearchPage(api: _api(backend)),
      ),
    );
    await tester.pump();

    final field = find.byType(TextField);
    await tester.enterText(field, 'N');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(field, 'Na');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(field, 'Nar');
    await tester.pump(const Duration(milliseconds: 100));

    // Chưa qua 350ms kể từ lần gõ cuối → chưa gọi mạng.
    expect(backend.searchHits, 0);

    // Gõ tiếp trong khi vẫn chưa hết debounce → bấm đè, vẫn chưa gọi mạng.
    await tester.enterText(field, 'Naruto');
    await tester.pump(const Duration(milliseconds: 300));
    expect(backend.searchHits, 0);

    // Qua đủ thời gian debounce → đúng một lần gọi search, gộp mọi lần gõ.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(backend.searchHits, 1);

    // Kết quả hiện ra.
    expect(find.text('Naruto'), findsWidgets);
  });

  testWidgets('query rỗng hiển thị chip lịch sử từ shared_preferences', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(
      {'search_history': ['One Piece', 'Berserk']},
    );
    final backend = _FakeBackend();
    await tester.pumpWidget(
      MaterialApp(home: SearchPage(api: _api(backend))),
    );
    await tester.pump(); // FutureBuilder đọc lịch sử
    await tester.pump();

    expect(find.text('One Piece'), findsOneWidget);
    expect(find.text('Berserk'), findsOneWidget);
    // Nguồn không hỗ trợ sort → không có khối "Truyện đọc nhiều".
    expect(find.text('Truyện đọc nhiều'), findsNothing);
    expect(find.text('Truyện hot'), findsNothing);
  });

  testWidgets('bấm × trên chip xoá từ khoá khỏi lịch sử', (tester) async {
    SharedPreferences.setMockInitialValues(
      {'search_history': ['One Piece', 'Berserk']},
    );
    final backend = _FakeBackend();
    await tester.pumpWidget(
      MaterialApp(
        home: SearchPage(api: _api(backend)),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('One Piece'), findsOneWidget);
    // Nút xoá nằm trong cùng chip của từ khoá đó.
    final chip = find
        .ancestor(of: find.text('One Piece'), matching: find.byType(InkWell))
        .first;
    await tester.tap(
      find.descendant(of: chip, matching: find.byIcon(Icons.close)),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('One Piece'), findsNothing);
    // Persist: đọc lại từ prefs không còn từ đã xoá.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('search_history'), ['Berserk']);
  });

  testWidgets('"Truyện đọc nhiều" hiển thị khi nguồn hỗ trợ sort', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final backend = _FakeBackend(supportsSort: true);
    await tester.pumpWidget(
      MaterialApp(
        home: SearchPage(api: _api(backend)),
      ),
    );
    await tester.pump(); // _loadHot chạy
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Truyện đọc nhiều'), findsOneWidget);
    expect(find.text('Truyện hot'), findsOneWidget);
  });

  testWidgets('"Truyện đọc nhiều" ẩn khi nguồn không hỗ trợ sort', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final backend = _FakeBackend(); // supportsSort = false
    await tester.pumpWidget(
      MaterialApp(
        home: SearchPage(api: _api(backend)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Truyện đọc nhiều'), findsNothing);
    expect(find.text('Truyện hot'), findsNothing);
  });

  test('SearchHistoryStore max 8 + merge vẫn đúng qua API', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SearchHistoryStore.instance;
    for (var i = 0; i < 10; i++) {
      await store.add('q$i');
    }
    expect(await store.history, hasLength(8));
    expect((await store.history).first, 'q9');
  });
}

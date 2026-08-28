import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/pages/plugins_page.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/source/manga_source.dart';
import 'package:me_truyen_tranh/services/source/source_backend.dart';
import 'package:me_truyen_tranh/theme/app_theme.dart';

class _EmptyBackend extends SourceBackend {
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

  // Nguồn mặc định lúc khởi tạo là fallback (đã active), nên để test được
  // nhánh "đổi sang nguồn hợp lệ" phải bấm vào một nguồn KHÁC có backend.
  final secondSource = SourceRegistry.supported.firstWhere(
    (s) => s.id != SourceRegistry.fallback.id,
  );

  MangaApi apiTwoSources() => MangaApi(
    backends: {
      SourceRegistry.fallback.id: _EmptyBackend(),
      secondSource.id: _EmptyBackend(),
    },
  );

  Future<void> pump(WidgetTester t, MangaApi api) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: PluginsPage(api: api)),
      ),
    );
    await t.pump();
  }

  testWidgets('đổi sang nguồn có backend: báo Đã chuyển, không ném', (t) async {
    await pump(t, apiTwoSources());
    await t.ensureVisible(find.text(secondSource.label));
    await t.tap(find.text(secondSource.label), warnIfMissed: false);
    await t.pump();
    expect(t.takeException(), isNull);
    expect(find.textContaining('Đã chuyển sang nguồn'), findsOneWidget);
  });

  testWidgets(
    'đổi sang nguồn không có backend: không ném + báo chưa lưu được',
    (t) async {
      final noBackend = SourceRegistry.supported.firstWhere(
        (s) => s.id != SourceRegistry.fallback.id && s.id != secondSource.id,
      );
      await pump(t, apiTwoSources());
      await t.ensureVisible(find.text(noBackend.label));
      // Danh sách nay dài (toàn bộ nguồn đăng ký) nên scroll mới xong animation
      // cuộn; chờ ổn định rồi mới tap để chạm đúng tile.
      await t.pumpAndSettle();
      await t.tap(find.text(noBackend.label), warnIfMissed: false);
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.textContaining('chưa lưu được'), findsOneWidget);
    },
  );

  testWidgets('liệt kê cả nguồn chưa port backend (xám, không bấm được)', (
    t,
  ) async {
    final noBackend = SourceRegistry.all.firstWhere((s) => !s.hasBackend);
    expect(noBackend.hasBackend, isFalse);
    await pump(t, apiTwoSources());
    // Nguồn không có backend được liệt kê — nhưng không tạo snackbar khi bấm.
    await t.ensureVisible(find.text(noBackend.label));
    await t.pumpAndSettle();
    await t.tap(find.text(noBackend.label), warnIfMissed: false);
    await t.pump();
    expect(find.byType(SnackBar), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('ô tìm lọc nhanh theo tên/host/mô tả', (t) async {
    await pump(t, apiTwoSources());
    // Từ khoá không khớp nguồn nào → không còn tile nguồn nào.
    await t.enterText(find.byType(TextField).first, 'zzz-khong-co-nguon');
    await t.pump();
    final all = SourceRegistry.all;
    for (final s in all.take(8)) {
      expect(find.text(s.label), findsNothing);
    }

    // Gõ đúng host một nguồn có backend → chính nguồn đó hiện (host + mô tả),
    // các nguồn khác không còn.
    await t.enterText(find.byType(TextField).first, secondSource.host);
    await t.pump();
    expect(find.text(secondSource.label), findsOneWidget);
    for (final s in SourceRegistry.all) {
      if (s.id != secondSource.id && s.host != secondSource.host) {
        expect(find.text(s.label), findsNothing);
      }
    }
  });
}

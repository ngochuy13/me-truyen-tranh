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

  // ----- Ẩn nguồn khỏi danh sách -----
  //
  // Catalog có 13 nguồn, nhiều site đã chết hẳn. Người dùng giấu chúng đi cho
  // gọn — nên hai điều phải đúng: giấu được thứ chết, và không bao giờ tự nhốt
  // mình (mất nguồn đang dùng, hoặc không còn đường hiện lại).
  const hideTip = 'Tắt — bỏ nguồn này khỏi trang chủ và tìm kiếm';
  const showTip = 'Bật lại — lấy truyện từ nguồn này';

  /// Gõ vào ô lọc để chỉ còn đúng một nguồn trên màn — 13 thẻ thì thẻ cần tìm
  /// nằm ngoài viewport, không tap được.
  Future<void> filter(WidgetTester t, String q) async {
    await t.enterText(find.byType(TextField), q);
    await t.pumpAndSettle();
  }

  final hideBtn = find.byTooltip(hideTip);
  final showBtn = find.byTooltip(showTip);

  testWidgets('ẩn một nguồn thì nó rời danh sách, Hoàn tác lấy lại', (t) async {
    await pump(t, apiTwoSources());
    await t.pumpAndSettle();
    await filter(t, secondSource.host);
    expect(find.text(secondSource.label), findsOneWidget);

    await t.tap(hideBtn);
    await t.pumpAndSettle();
    expect(find.text(secondSource.label), findsNothing);
    expect(await HiddenSourceStore.read(), {secondSource.id});

    // Bấm nhầm nút mắt là chuyện thường — lối về phải nằm ngay đó.
    await t.tap(find.text('Hoàn tác'));
    await t.pumpAndSettle();
    expect(find.text(secondSource.label), findsOneWidget);
    expect(await HiddenSourceStore.read(), isEmpty);
  });

  testWidgets('nguồn đang dùng không có nút ẩn', (t) async {
    // Ẩn nốt nguồn đang dùng là tự nhốt mình: dòng đang chọn biến mất và không
    // còn đường đổi sang nguồn khác.
    await pump(t, apiTwoSources());
    await t.pumpAndSettle();
    await filter(t, SourceRegistry.fallback.host);
    expect(find.text(SourceRegistry.fallback.label), findsOneWidget);
    expect(hideBtn, findsNothing);
  });

  testWidgets('"Xem" mở lại nhóm đã ẩn để hiện từng nguồn', (t) async {
    await pump(t, apiTwoSources());
    await t.pumpAndSettle();
    await filter(t, secondSource.host);
    await t.tap(hideBtn);
    await t.pumpAndSettle();

    expect(find.text('Đang tắt 1 nguồn'), findsOneWidget);
    await t.tap(find.text('Xem'));
    await t.pumpAndSettle();

    expect(find.text(secondSource.label), findsOneWidget);
    await t.tap(showBtn);
    await t.pumpAndSettle();
    expect(await HiddenSourceStore.read(), isEmpty);
    expect(find.text('Đang tắt 1 nguồn'), findsNothing);
  });

  testWidgets('nguồn đã ẩn từ lần mở trước không hiện lại ở lần mở sau', (
    t,
  ) async {
    await HiddenSourceStore.write({secondSource.id});
    await pump(t, apiTwoSources());
    await t.pumpAndSettle();
    await filter(t, secondSource.host);
    expect(find.text(secondSource.label), findsNothing);
    expect(find.text('Xem nguồn đã tắt'), findsOneWidget);
  });

  testWidgets('nguồn đang dùng vẫn hiện dù nằm trong danh sách đã ẩn', (
    t,
  ) async {
    // Xảy ra thật khi phục hồi sao lưu của máy khác: máy đó giấu đúng nguồn máy
    // này đang chạy.
    await HiddenSourceStore.write({SourceRegistry.fallback.id});
    await pump(t, apiTwoSources());
    await t.pumpAndSettle();
    await filter(t, SourceRegistry.fallback.host);
    expect(find.text(SourceRegistry.fallback.label), findsOneWidget);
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

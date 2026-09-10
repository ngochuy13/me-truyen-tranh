import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/pages/home_page.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/source/manga_source.dart';
import 'package:me_truyen_tranh/services/source/source_backend.dart';
import 'package:me_truyen_tranh/services/truyenqq/truyenqq_source.dart';
import 'package:me_truyen_tranh/theme/app_theme.dart';
import 'package:me_truyen_tranh/widgets/active_filter_chip.dart';

/// Nguồn trả một trang đủ dài để lưới cao hơn màn (các trang sau rỗng) — cho
/// ca cuộn.
class _LongFeedBackend extends SourceBackend {
  @override
  String? get referer => null;
  @override
  void setLang(MangaLang lang) {}
  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async => [
    if (page == 1)
      for (var i = 0; i < 30; i++) Manga(id: 'truyen-$i', title: 'Truyện $i'),
  ];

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

/// Home: bộ lọc + chip xoá. Xác nhận chip bộ lọc đang active hiện ra, bấm "Xoá
/// tất cả" đưa về mặc định (nguồn giữ nguyên). Dựng bằng MockClient để không
/// chạm mạng thật.
void main() {
  String html(String num) =>
      '''
<html><body>
<div class="detail-main-info">
  <div class="main-info-right">
    <h1 class="title-image">Truyện $num</h1>
  </div>
</div>
<div class="list-chapter"> <nav><a href="/truyen-tranh/t$num/chuong-1">C1</a></nav></div>
</body></html>
''';

  final client = MockClient((req) async {
    if (req.url.path.contains('/truyen-tranh/')) {
      return http.Response.bytes(
        utf8.encode(html('1')),
        200,
        headers: {'content-type': 'text/html; charset=utf-8'},
      );
    }
    // Trang danh sách truyện — cần ít nhất một mục để grid render.
    return http.Response.bytes(
      utf8.encode('''
<html><body>
<div class="book-item">
  <a href="/truyen-tranh/test-1/chuong-1"></a>
  <div class="title"><a href="/truyen-tranh/test-1">Truyện 1</a></div>
</div>
</body></html>
'''),
      200,
    );
  });

  MangaApi api() =>
      MangaApi(backends: {'truyenqq': TruyenQQBackend(client: client)});

  Future<void> pump(WidgetTester tester, MangaApi a) async {
    tester.view.physicalSize = const Size(500, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: HomePage(api: a)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('không lọc gì thì không có chip xoá', (tester) async {
    await pump(tester, api());
    expect(find.byType(ActiveFilterChip), findsNothing);
  });

  testWidgets(
    'đổi sắp xếp → hiện chip tương ứng, "Xoá tất cả" đưa về mặc định',
    (tester) async {
      await pump(tester, api());

      // Mở menu sắp xếp, chọn "Đọc nhiều".
      await tester.tap(find.text('Mới cập nhật'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đọc nhiều').last);
      await tester.pumpAndSettle();

      // Chỉ mã sort lệch → một chip "Đọc nhiều" + chip "Xoá tất cả".
      expect(find.text('Đọc nhiều'), findsWidgets);
      expect(find.text('Xoá tất cả'), findsOneWidget);

      // Bấm "Xoá tất cả" → về mặc định, không còn chip nào.
      await tester.tap(find.text('Xoá tất cả'));
      await tester.pumpAndSettle();
      expect(find.byType(ActiveFilterChip), findsNothing);
      expect(find.text('Mới cập nhật'), findsOneWidget);
    },
  );

  // Tiêu đề + ô tìm kiếm + bộ lọc từng nằm ngoài vùng cuộn, ghim chết gần nửa
  // màn điện thoại. Giờ chúng trôi đi cùng lưới; riêng thanh tiêu đề nổi lại
  // khi vuốt ngược lên.
  testWidgets(
    'cuộn xuống: tiêu đề, ô tìm kiếm, bộ lọc trôi đi; vuốt ngược lên thì chỉ '
    'thanh tiêu đề hiện lại',
    (tester) async {
      await pump(
        tester,
        MangaApi(backends: {SourceRegistry.fallback.id: _LongFeedBackend()}),
      );
      final title = find.text('Truyện mới');
      final search = find.byType(TextField);
      final sort = find.text('Mới cập nhật');
      final feed = find.byType(CustomScrollView);
      for (final header in [title, search, sort]) {
        expect(header.hitTestable(), findsOneWidget);
      }

      // Qua hết phần đầu trang lẫn hero.
      await tester.drag(feed, const Offset(0, -900));
      await tester.pump();
      for (final header in [title, search, sort]) {
        expect(header.hitTestable(), findsNothing);
      }

      // Vuốt ngược một đoạn ngắn: thanh tiêu đề nổi lại, phần còn lại vẫn
      // khuất — không phải cuộn về đầu trang mới bấm được làm mới. Phải có
      // khung hình GIỮA lúc kéo như ngón tay thật: thanh nổi chỉ bung ra khi
      // layout thấy người dùng đang kéo lên (`tester.drag` nhả tay trước khi
      // kịp dựng khung nào, lúc đó hướng cuộn đã về idle).
      final finger = await tester.startGesture(tester.getCenter(feed));
      for (var i = 0; i < 3; i++) {
        await finger.moveBy(const Offset(0, 50));
        await tester.pump();
      }
      await finger.up();
      await tester.pump();
      expect(title.hitTestable(), findsOneWidget);
      expect(search.hitTestable(), findsNothing);
      expect(sort.hitTestable(), findsNothing);
    },
  );
}

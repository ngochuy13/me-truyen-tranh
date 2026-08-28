import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:me_truyen_tranh/pages/home_page.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/truyenqq/truyenqq_source.dart';
import 'package:me_truyen_tranh/theme/app_theme.dart';
import 'package:me_truyen_tranh/widgets/active_filter_chip.dart';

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
}

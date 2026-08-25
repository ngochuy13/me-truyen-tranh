import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/pages/detail_page.dart';
import 'package:me_truyen_tranh/widgets/status_views.dart';

void main() {
  test('MangaFilter copyWith giữ nguyên trường không đổi', () {
    const f = MangaFilter();
    final g = f.copyWith(sort: MangaSort.rating);
    expect(g.sort, MangaSort.rating);
    expect(g.status, MangaStatus.all);
    expect(g.lang, MangaLang.vi);
  });

  testWidgets('ErrorView hiện thị thông điệp và nút Thử lại', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ErrorView(message: 'Mất mạng', onRetry: _noop),
        ),
      ),
    );
    expect(find.text('Mất mạng'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('ErrorView bấm Thử lại gọi callback', (tester) async {
    var called = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ErrorView(message: 'x', onRetry: () => called++)),
      ),
    );
    await tester.tap(find.text('Thử lại'));
    expect(called, 1);
  });
}

void _noop() {}

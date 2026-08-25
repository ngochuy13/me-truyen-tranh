import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/theme/app_theme.dart';
import 'package:me_truyen_tranh/widgets/app_logo.dart';

/// Logo trong app phải là **cùng một hình** với icon launcher: cùng glyph,
/// cùng bảng màu thương hiệu (`tool/make_app_icon.py` đọc đúng hai token này).
void main() {
  Future<void> pumpLogo(
    WidgetTester tester,
    Widget logo, {
    double width = 208,
    Brightness brightness = Brightness.light,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: brightness == Brightness.dark
            ? AppTheme.dark()
            : AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: SizedBox(width: width, child: logo),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('dùng đúng glyph và gradient thương hiệu', (tester) async {
    await pumpLogo(tester, const AppLogo(size: 40));
    expect(tester.takeException(), isNull);

    expect(tester.widget<Icon>(find.byType(Icon)).icon, AppBrand.mark);

    final decorated = tester
        .widgetList<Container>(find.byType(Container))
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .firstWhere((d) => d.gradient != null);
    expect(decorated.gradient, AppBrand.gradient);
  });

  testWidgets('showText kèm tên app', (tester) async {
    await pumpLogo(tester, const AppLogo(size: 40, showText: true));
    expect(find.text('Mê Truyện'), findsOneWidget);
    expect(find.text('TRANH'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // Thanh điều hướng mở rộng chỉ rộng 208 — chữ phải tự cắt chứ không tràn.
  testWidgets('không tràn ở bề ngang chật của thanh điều hướng', (
    tester,
  ) async {
    for (final brightness in Brightness.values) {
      await pumpLogo(
        tester,
        const AppLogo(size: 44, showText: true),
        width: 140,
        brightness: brightness,
      );
      expect(tester.takeException(), isNull, reason: brightness.name);
    }
  });
}

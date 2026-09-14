import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:me_truyen_tranh/pages/account/account_login_form.dart';

/// Biểu mẫu đăng nhập hiện lại mỗi lần phiên hết hạn, nên email của lần trước
/// phải được điền sẵn — và hai ô phải khai báo autofillHints, nếu không
/// Keychain/Autofill của hệ điều hành sẽ không bao giờ mời lưu mật khẩu.
void main() {
  Future<void> pumpForm(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AccountLoginForm())),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('điền sẵn email đã đăng nhập lần trước', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'auth_login_email': 'doc.gia@example.com',
    });

    await pumpForm(tester);

    expect(find.text('doc.gia@example.com'), findsOneWidget);
  });

  testWidgets('chưa từng đăng nhập thì ô Email để trống', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await pumpForm(tester);

    final email = tester.widget<TextField>(find.byType(TextField).first);
    expect(email.controller?.text, isEmpty);
  });

  testWidgets('hai ô khai báo autofillHints cho Keychain', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await pumpForm(tester);

    expect(find.byType(AutofillGroup), findsOneWidget);
    final fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();
    expect(fields.first.autofillHints, contains(AutofillHints.username));
    expect(fields.last.autofillHints, contains(AutofillHints.password));
  });
}

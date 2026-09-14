import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:me_truyen_tranh/services/account/account_controller.dart';
import 'package:me_truyen_tranh/services/account/firebase_auth_rest.dart';

/// Dựng MockClient trả về đúng shape phản hồi của Firebase Identity Toolkit.
http.Client _fbClient({
  Map<String, dynamic>? ok,
  Map<String, dynamic>? error,
  int status = 200,
}) {
  return MockClient((req) async {
    if (error != null) {
      return http.Response(
        json.encode({
          'error': {'message': '${error['code']}'},
        }),
        error['status'] as int? ?? 400,
      );
    }
    return http.Response(
      json.encode(
        ok ??
            {
              'idToken': 'id-abc',
              'refreshToken': 'rt-abc',
              'localId': 'uid-1',
              'email': 'a@b.c',
            },
      ),
      status,
      headers: {'content-type': 'application/json'},
    );
  });
}

FirebaseAuthRest _rest(http.Client client, {String key = 'test-key'}) =>
    FirebaseAuthRest(client: client, apiKey: key);

void main() {
  group('FirebaseAuthRest', () {
    test('signIn ném FirebaseAuthException khi mật khẩu sai', () async {
      final fb = _rest(
        _fbClient(error: {'code': 'INVALID_LOGIN_CREDENTIALS', 'status': 400}),
      );
      expect(
        () => fb.signIn('a@b.c', 'sai'),
        throwsA(
          predicate(
            (e) =>
                e is FirebaseAuthException &&
                e.message == 'Email hoặc mật khẩu không đúng.',
          ),
        ),
      );
    });

    test('signIn trả session đủ idToken/refreshToken/localId', () async {
      final fb = _rest(_fbClient());
      final s = await fb.signIn(' a@b.c ', 'pass');
      expect(s.idToken, 'id-abc');
      expect(s.refreshToken, 'rt-abc');
      expect(s.localId, 'uid-1');
    });

    test('signUp trả session khi đăng ký email mới', () async {
      final fb = _rest(_fbClient());
      final s = await fb.signUp('mới@x.y', '123456');
      expect(s.localId, isNotEmpty);
    });
  });

  group('AccountController (không cần Firebase thật)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('isConfigured=false khi chưa đổ API key', () {
      AccountController.instance.forTest(auth: _rest(_fbClient(), key: ''));
      expect(AccountController.instance.isConfigured, isFalse);
    });

    test('login thành công thì isLoggedIn true + lưu phiên', () async {
      AccountController.instance.forTest(auth: _rest(_fbClient()));
      await AccountController.instance.login('a@b.c', 'pass');
      expect(AccountController.instance.isLoggedIn, isTrue);
      expect(AccountController.instance.user!.id, 'uid-1');
      // Phiên đã ghi xuống SharedPreferences.
      final p = await SharedPreferences.getInstance();
      expect(p.getString('auth_token'), 'id-abc');
    });

    test('login sai mật khẩu ném FirebaseAuthException + không lưu', () async {
      AccountController.instance.forTest(
        auth: _rest(
          _fbClient(
            error: {'code': 'INVALID_LOGIN_CREDENTIALS', 'status': 400},
          ),
        ),
      );
      await expectLater(
        AccountController.instance.login('a@b.c', 'sai'),
        throwsA(isA<FirebaseAuthException>()),
      );
      expect(AccountController.instance.isLoggedIn, isFalse);
    });

    test('logout xoá phiên + trạng thái', () async {
      AccountController.instance.forTest(auth: _rest(_fbClient()));
      await AccountController.instance.login('a@b.c', 'pass');
      await AccountController.instance.logout();
      expect(AccountController.instance.isLoggedIn, isFalse);
      final p = await SharedPreferences.getInstance();
      expect(p.getString('auth_token'), isNull);
    });

    test('nhớ email đăng nhập, giữ nguyên sau khi đăng xuất', () async {
      AccountController.instance.forTest(auth: _rest(_fbClient()));
      await AccountController.instance.login('  a@b.c  ', 'pass');
      expect(await AccountController.instance.lastEmail(), 'a@b.c');
      // Đăng xuất chỉ xoá phiên: email còn lại để lần sau điền sẵn.
      await AccountController.instance.logout();
      expect(await AccountController.instance.lastEmail(), 'a@b.c');
    });

    test('login hỏng thì không ghi đè email đã nhớ', () async {
      AccountController.instance.forTest(
        auth: _rest(
          _fbClient(
            error: {'code': 'INVALID_LOGIN_CREDENTIALS', 'status': 400},
          ),
        ),
      );
      await expectLater(
        AccountController.instance.login('go-nham@x.y', 'sai'),
        throwsA(isA<FirebaseAuthException>()),
      );
      expect(await AccountController.instance.lastEmail(), isEmpty);
    });

    test('setEnabled(false) tự đăng xuất', () async {
      AccountController.instance.forTest(auth: _rest(_fbClient()));
      await AccountController.instance.login('a@b.c', 'pass');
      await AccountController.instance.setEnabled(false);
      expect(AccountController.instance.isLoggedIn, isFalse);
    });
  });
}

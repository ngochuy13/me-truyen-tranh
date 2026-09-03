import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:me_truyen_tranh/services/sync/firestore_doc.dart';
import 'package:me_truyen_tranh/services/sync/sync_code.dart';
import 'package:me_truyen_tranh/services/sync/sync_crypto.dart';
import 'package:me_truyen_tranh/services/sync/sync_service.dart';
import 'package:me_truyen_tranh/services/sync/sync_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SyncStore.instance.resetForTest();
    SyncService.instance.resetForTest();
  });

  group('SyncCode', () {
    test('parse chấp nhận mã hợp lệ và thường hoá dấu gạch/viết thường', () {
      final code = SyncCode.parse('abcd-efgh-jkmn-pqrs-tvwx');
      expect(code.normalized, 'ABCDEFGHJKMNPQRSTVWX');
    });

    test('parse sửa hộ ký tự dễ nhìn nhầm (O→0, I/L→1)', () {
      final code = SyncCode.parse('oooo-iiil-0000-1111-2222');
      expect(code.normalized, '00001111000011112222');
    });

    test('parse ném khi sai độ dài', () {
      expect(() => SyncCode.parse('ngắn'), throwsA(isA<SyncCodeException>()));
    });

    test('generate cho mã 20 ký tự đúng bảng chữ', () {
      final code = SyncCode.generate();
      expect(code.normalized.length, 20);
      for (final ch in code.normalized.split('')) {
        expect(SyncCode.alphabet, contains(ch));
      }
    });

    test('docId 32 hex + keyBytes 32 byte, khác nhau về bản chất', () {
      final code = SyncCode.parse('ABCDEFGHJKMNPQRSTVWX');
      expect(RegExp(r'^[0-9a-f]{32}$').hasMatch(code.docId), isTrue);
      expect(code.keyBytes.length, 32);
    });
  });

  group('SyncCrypto', () {
    test('seal rồi open ra đúng chuỗi gốc', () {
      final key = SyncCode.parse('ABCDEFGHJKMNPQRSTVWX').keyBytes;
      final blob = SyncCrypto.seal('{"x":1}', key);
      // Base64 không tiết lộ nội dung thô.
      expect(blob, isNot(contains('"x":1')));
      expect(SyncCrypto.open(blob, key), '{"x":1}');
    });

    test('open với sai khoá ném SyncCryptoException', () {
      final a = SyncCode.parse('ABCDEFGHJKMNPQRSTVWX').keyBytes;
      final b = SyncCode.parse('ABCDEFGHJKMNPQRSTVWY').keyBytes;
      final blob = SyncCrypto.seal('dữ liệu', a);
      expect(
        () => SyncCrypto.open(blob, b),
        throwsA(isA<SyncCryptoException>()),
      );
    });
  });

  group('FirestoreDoc (MockClient)', () {
    test('get 404 trả null (document chưa tồn tại — không phải lỗi)', () async {
      final client = MockClient((req) async => http.Response('{}', 404));
      final doc = FirestoreDoc(client: client, projectId: 'p');
      expect(await doc.get('abc', idToken: 't'), isNull);
    });

    test('get đọc blob/updatedAt/device từ fields', () async {
      final client = MockClient(
        (req) async => http.Response(
          jsonEncode({
            'fields': {
              'blob': {'stringValue': 'blob-x'},
              'updatedAt': {'integerValue': '123'},
              'device': {'stringValue': 'Mac'},
            },
          }),
          200,
        ),
      );
      final doc = FirestoreDoc(client: client, projectId: 'p');
      final res = await doc.get('abc', idToken: 't');
      expect(res!.blob, 'blob-x');
      expect(res.updatedAt, 123);
      expect(res.device, 'Mac');
    });

    test('put gửi PATCH với đúng body và bearer', () async {
      late http.Request captured;
      final client = MockClient((req) async {
        captured = req;
        return http.Response('{}', 200);
      });
      final doc = FirestoreDoc(client: client, projectId: 'p');
      await doc.put(
        'abc',
        idToken: 't',
        blob: 'blob',
        updatedAt: 5,
        device: 'Mac',
      );
      expect(captured.method, 'PATCH');
      expect(captured.headers['authorization'], 'Bearer t');
      expect(captured.url.path, contains('/sync/abc'));
      expect(jsonDecode(captured.body)['fields']['blob'], {
        'stringValue': 'blob',
      });
    });

    test('put quá 900KB ném SyncNetworkException', () async {
      final client = MockClient((req) async => http.Response('{}', 200));
      final doc = FirestoreDoc(client: client, projectId: 'p');
      await expectLater(
        doc.put(
          'abc',
          idToken: 't',
          blob: 'x' * (FirestoreDoc.maxBlobBytes + 1),
          updatedAt: 1,
          device: 'd',
        ),
        throwsA(isA<SyncNetworkException>()),
      );
    });

    test('401 ném SyncAuthException (để làm mới token)', () async {
      final client = MockClient((req) async => http.Response('{}', 401));
      final doc = FirestoreDoc(client: client, projectId: 'p');
      await expectLater(
        doc.get('abc', idToken: 't'),
        throwsA(isA<SyncAuthException>()),
      );
    });
  });

  group('SyncStore', () {
    test('saveCode rồi đọc lại được mã', () async {
      await SyncStore.instance.load();
      final code = SyncCode.parse('ABCDEFGHJKMNPQRSTVWX');
      await SyncStore.instance.saveCode(code);
      expect(SyncStore.instance.code, code);
    });

    test('deviceName sinh ổn định sau lần đầu', () async {
      await SyncStore.instance.load();
      final name = SyncStore.instance.deviceName;
      expect(name, isNotEmpty);
      expect(SyncStore.instance.deviceName, name);
    });
  });

  group('SyncService', () {
    // Chốt chặn cho `config.dart`: khoá đồng bộ là const lúc biên dịch nên
    // không tiêm được ở test — cách duy nhất bắt được việc ai đó xoá trắng nó
    // là kiểm ngay cờ này. Trượt cái này thì mọi lượt đồng bộ hỏng lúc chạy
    // thật, mà test mạng lại vẫn xanh vì dùng client giả.
    test('config.dart đã đổ khoá đồng bộ', () {
      expect(
        SyncService.instance.isConfigured,
        isTrue,
        reason: 'syncProjectId + syncApiKey trong config.dart đang trống',
      );
    });

    test('chưa configure() thì syncNow không đụng mạng', () async {
      await SyncStore.instance.load();
      final result = await SyncService.instance.syncNow();
      expect(result.pushed, isFalse);
      expect(result.pulled.isEmpty, isTrue);
    });
  });
}

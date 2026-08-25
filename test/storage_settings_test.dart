import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/services/storage/storage_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Thư mục tải truyện do người dùng chọn: phải nhớ được, phải từ chối thư mục
/// không ghi được, và phải quay về mặc định được.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;
  final settings = StorageSettings.instance;

  /// path_provider là plugin nền tảng — trong test không có bản cài đặt thật,
  /// nên giả lập kênh để `defaultRoot` giải được.
  void mockDocumentsDir(String path) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async =>
              call.method == 'getApplicationDocumentsDirectory' ? path : null,
        );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tmp = await Directory.systemTemp.createTemp('storage_settings_');
    mockDocumentsDir('${tmp.path}${Platform.pathSeparator}docs');
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('đổi thư mục thì nhớ lại và không còn là mặc định', () async {
    final target = '${tmp.path}${Platform.pathSeparator}truyen';
    await settings.setRoot(target);

    expect(settings.root.value, target);
    expect(settings.isDefault, isFalse);
    // Thư mục chưa có phải được tạo, không bắt người dùng tự mkdir.
    expect(await Directory(target).exists(), isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('download_root'), target);
  });

  test('không để lại file dò ghi sau khi kiểm tra', () async {
    await settings.setRoot(tmp.path);
    final leftovers = tmp.listSync().map((e) => e.path.split('/').last);
    expect(leftovers, isNot(contains('.write_test')));
  });

  test('thư mục không ghi được thì ném, không lặng lẽ nhận', () async {
    final readOnly = Directory('${tmp.path}/khoa')..createSync();
    await readOnly.parent.parent.exists(); // giữ tmp sống
    // Bỏ hết quyền ghi -> `create` bên trong sẽ hỏng.
    await Process.run('chmod', ['500', readOnly.path]);
    addTearDown(() => Process.run('chmod', ['700', readOnly.path]));

    await expectLater(
      settings.setRoot('${readOnly.path}/con'),
      throwsA(isA<FileSystemException>()),
    );
  }, skip: Platform.isWindows);

  test('reset đưa về mặc định và xoá lựa chọn đã lưu', () async {
    await settings.setRoot(tmp.path);
    await settings.resetRoot();

    expect(settings.isDefault, isTrue);
    expect(settings.root.value, settings.defaultRoot);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('download_root'), isNull);
  });

  test('đường dẫn rỗng coi như về mặc định', () async {
    await settings.setRoot(tmp.path);
    await settings.setRoot('   ');
    expect(settings.isDefault, isTrue);
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/services/download/download_manager.dart';
import 'package:me_truyen_tranh/services/storage/persist.dart';
import 'package:me_truyen_tranh/services/storage/storage_cleaner.dart';
import 'package:me_truyen_tranh/services/storage/storage_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dọn dẹp phải xoá đúng thứ cần xoá và **không đụng** thứ khác — thư mục lưu
/// là do người dùng chọn nên có thể có sẵn đồ của họ trong đó.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;
  // Gọi thẳng `DownloadManager.instance` ở trong test: giữ nó trong biến cấp
  // `main()` thì constructor (có dựng `http.Client`) chạy ngoài test zone và
  // ném ngay lúc nạp file.

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tmp = await Directory.systemTemp.createTemp('cleaner_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => call.method == 'getApplicationDocumentsDirectory'
              ? tmp.path
              : null,
        );
    await StorageSettings.instance.load();
    // Manifest sạch cho mỗi case (singleton sống xuyên suốt file test).
    await DownloadManager.instance.deleteAllDownloads();
    await DownloadManager.instance.init();
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  /// Tạo một chương "đã tải" thật: có file ảnh + có mục trong manifest.
  Future<void> addChapter(String mangaId, String chapterId, int pages) async {
    final root = await PersistFile.mangaRoot();
    final dir = Directory('${root.path}/$mangaId/$chapterId');
    await dir.create(recursive: true);
    for (var i = 0; i < pages; i++) {
      await File('${dir.path}/$i.jpg').writeAsString('x');
    }
    // Ghi thẳng manifest: enqueue sẽ đi tải mạng thật.
    final raw = await PersistFile.readMap('downloads');
    final items = Map<String, dynamic>.from(raw['items'] as Map? ?? {});
    final meta = Map<String, dynamic>.from(raw['meta'] as Map? ?? {});
    items['$mangaId:$chapterId'] = pages;
    meta['$mangaId:$chapterId'] = {'manga': mangaId, 'chapter': chapterId};
    await PersistFile.writeMap('downloads', {'items': items, 'meta': meta});
    await DownloadManager.instance.init();
  }

  group('dọn mục hỏng', () {
    test('gỡ chương mất file, giữ chương còn nguyên', () async {
      await addChapter('truyen-a', 'chap-1', 2);
      await addChapter('truyen-b', 'chap-1', 2);
      // Xoá file của truyện B sau lưng app (đổi thư mục / xoá bằng Finder).
      final root = await PersistFile.mangaRoot();
      await Directory('${root.path}/truyen-b').delete(recursive: true);

      final outcome = await StorageCleaner.pruneMissing();

      expect(outcome.count, 1);
      expect(
        DownloadManager.instance.isDownloaded('truyen-b', 'chap-1'),
        isFalse,
      );
      expect(
        DownloadManager.instance.isDownloaded('truyen-a', 'chap-1'),
        isTrue,
      );
    });

    test('không có gì hỏng thì báo 0 và không đụng manifest', () async {
      await addChapter('truyen-a', 'chap-1', 2);
      final outcome = await StorageCleaner.pruneMissing();
      expect(outcome.count, 0);
      expect(
        DownloadManager.instance.isDownloaded('truyen-a', 'chap-1'),
        isTrue,
      );
    });
  });

  group('xoá chương đã tải', () {
    test('xoá file + manifest, dọn cả thư mục truyện rỗng', () async {
      await addChapter('truyen-a', 'chap-1', 3);
      await addChapter('truyen-a', 'chap-2', 3);

      final outcome = await StorageCleaner.deleteAllChapters();

      expect(outcome.count, 2);
      expect(
        DownloadManager.instance.isDownloaded('truyen-a', 'chap-1'),
        isFalse,
      );
      final root = await PersistFile.mangaRoot();
      expect(await Directory('${root.path}/truyen-a').exists(), isFalse);
    });

    test('không đụng file lạ trong thư mục gốc', () async {
      await addChapter('truyen-a', 'chap-1', 1);
      // Người dùng có thể trỏ thư mục lưu vào chỗ đã có đồ của họ.
      final root = await PersistFile.mangaRoot();
      final mine = File('${root.path}/ghi-chu-cua-toi.txt');
      await mine.writeAsString('đừng xoá tôi');

      await StorageCleaner.deleteAllChapters();

      expect(await mine.exists(), isTrue);
      expect(await mine.readAsString(), 'đừng xoá tôi');
    });
  });

  group('xoá file CBZ', () {
    test('chỉ xoá .cbz, chừa file khác', () async {
      final dir = await PersistFile.exportRoot();
      await File('${dir.path}/a.cbz').writeAsString('zip');
      await File('${dir.path}/b.cbz').writeAsString('zip');
      final keep = File('${dir.path}/ghi-chu.txt');
      await keep.writeAsString('giữ lại');

      final outcome = await StorageCleaner.deleteExports();

      expect(outcome.count, 2);
      expect(await keep.exists(), isTrue);
      expect(dir.listSync().length, 1);
    });

    test('thư mục rỗng thì báo 0, không ném', () async {
      final outcome = await StorageCleaner.deleteExports();
      expect(outcome.count, 0);
    });
  });

  test('manifest có key hỏng cũng được dọn, không làm sập', () async {
    await PersistFile.writeMap('downloads', {
      'items': {'key-khong-co-dau-hai-cham': 3},
      'meta': <String, dynamic>{},
    });
    await DownloadManager.instance.init();

    final outcome = await StorageCleaner.pruneMissing();

    expect(outcome.count, 1);
    final raw = jsonDecode(
      await File(await PersistFile.fileFor('downloads')).readAsString(),
    );
    expect((raw['items'] as Map), isEmpty);
  });
}

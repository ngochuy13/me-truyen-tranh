import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:me_truyen_tranh/services/download/download_manager.dart';
import 'package:me_truyen_tranh/services/storage/persist.dart';
import 'package:me_truyen_tranh/services/storage/storage_settings.dart';
import 'package:me_truyen_tranh/services/source/image_headers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Header tải ảnh download phụ thuộc nguồn đang chọn (qua [ImageHeaders])
/// — kiểm cả hai nhánh: null (MangaDex) và có Referer (TruyenQQ, CDN chặn
/// hotlink). Reset singleton giữa các case vì nó là toàn cục dùng chung.
void main() {
  tearDown(() {
    ImageHeaders.instance.referer.value = null;
    downloadConcurrency = 4;
  });

  test('downloadImageHeaders: null referer → không header (MangaDex)', () {
    ImageHeaders.instance.referer.value = null;
    expect(downloadImageHeaders(), isEmpty);
  });

  test('downloadImageHeaders: có referer → gửi đúng nguồn', () {
    ImageHeaders.instance.referer.value = 'https://truyenqqko.com/';
    expect(downloadImageHeaders(), {'Referer': 'https://truyenqqko.com/'});
  });

  group('downloadPages', () {
    late Directory dir;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('dl_test_');
    });

    tearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });

    test(
      'pool tải đủ N trang, không sót/không trùng, tiến độ đơn điệu tăng',
      () async {
        final progress = <int>[];
        final written = <String>[];
        Future<void> trackDownload(String url, File file) async {
          written.add(url);
          await file.writeAsString(url, flush: true);
        }

        final count = 23; // > 4 (concurrency) để chắc có nhiều vòng worker.
        await downloadPages(
          [for (var i = 0; i < count; i++) 'f$i.jpg'],
          dir.path,
          onPage: progress.add,
          shouldCancel: () => false,
          download: trackDownload,
        );

        // Không sót, không trùng; đủ file trên đĩa.
        expect(written.toSet().length, count);
        final files = dir.listSync().whereType<File>().length;
        expect(files, count);
        // Tiến độ đơn điệu tăng tới đúng tổng (bug B2: pool xong lệch thứ tự
        // nhưng đếm theo số trang đã xong, không theo index).
        expect(progress, List<int>.generate(count, (i) => i + 1));
        expect(progress.last, count);
      },
    );

    test('resume: trang đã có trên đĩa thì bỏ qua, không tải lại', () async {
      final target = File('${dir.path}/2.jpg');
      await target.writeAsString('CÓ SẴN', flush: true);

      final written = <String>[];
      Future<void> trackDownload(String url, File file) async {
        written.add(url);
        await file.writeAsString(url, flush: true);
      }

      await downloadPages(
        ['a.jpg', 'b.jpg', 'c.jpg', 'd.jpg'],
        dir.path,
        onPage: (_) {},
        shouldCancel: () => false,
        download: trackDownload,
      );

      expect(written, isNot(contains('c.jpg'))); // trang 2 không tải lại
      expect(written.toSet().length, 3);
      expect(await target.readAsString(), 'CÓ SẴN'); // không bị ghi đè
    });

    test(
      'huỷ: worker dừng thật khi shouldCancel, không tải phần còn lại',
      () async {
        // Chạy nối tiếp (concurrency 1) để kịch bản huỷ chính xác, không phụ
        // thuộc thứ tự hoàn thành của pool.
        downloadConcurrency = 1;
        var downloadsStarted = 0;
        final progress = <int>[];

        await downloadPages(
          ['a.jpg', 'b.jpg', 'c.jpg', 'd.jpg', 'e.jpg', 'f.jpg'],
          dir.path,
          onPage: progress.add,
          shouldCancel: () => downloadsStarted >= 3,
          download: (url, file) async {
            downloadsStarted++;
            await file.writeAsString(url, flush: true);
          },
        );

        // Đúng 3 trang đầu được tải rồi dừng hẳn — không còn d, e, f.
        expect(downloadsStarted, 3);
        final files = dir.listSync().whereType<File>().length;
        expect(files, 3);
        // Trang đang tải dở khi cancel bật được ghi đĩa nhưng không đếm vào
        // tiến độ (onPage chỉ chạy khi not-cancelled) — tiến độ vẫn đơn điệu.
        expect(progress, [1, 2]);
      },
    );
  });

  group('retry tải ảnh qua _client (MockClient)', () {
    late Directory dir;
    late File out;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('dl_retry_');
      out = File('${dir.path}/a.jpg');
    });

    tearDown(() async {
      // Singleton dùng chung — trả về client thật để không ảnh hưởng test sau.
      DownloadManager.instance.httpClient = http.Client();
      if (await dir.exists()) await dir.delete(recursive: true);
    });

    test('500 rồi 200 → retry rồi tải được, không ném', () async {
      var calls = 0;
      DownloadManager.instance.httpClient = MockClient((req) async {
        calls++;
        return calls == 1
            ? http.Response('err', 500)
            : http.Response('OK', 200);
      });

      await DownloadManager.instance.downloadToFile('http://x/a.jpg', out);

      expect(calls, 2); // đúng 1 lần retry sau 500
      expect(await out.readAsString(), 'OK');
    });

    test('MockClient ném (nghi mạng) → retry rồi 200', () async {
      var calls = 0;
      DownloadManager.instance.httpClient = MockClient((req) async {
        calls++;
        if (calls == 1) throw Exception('net down');
        return http.Response('OK', 200);
      });

      await DownloadManager.instance.downloadToFile('http://x/a.jpg', out);

      expect(calls, 2);
      expect(await out.readAsString(), 'OK');
    });

    test(
      'status 500 3 lần liên tiếp → hết retry, ném và không ghi file',
      () async {
        var calls = 0;
        DownloadManager.instance.httpClient = MockClient((req) async {
          calls++;
          return http.Response('err', 500);
        });

        await expectLater(
          DownloadManager.instance.downloadToFile('http://x/a.jpg', out),
          throwsA(isA<HttpStatusException>()),
        );

        expect(calls, maxDownloadAttempts); // retry đúng tối đa, không vượt quá
        expect(await out.exists(), isFalse);
      },
    );

    test('404 vĩnh viễn → KHÔNG retry, chỉ 1 lần', () async {
      var calls = 0;
      DownloadManager.instance.httpClient = MockClient((req) async {
        calls++;
        return http.Response('not found', 404);
      });

      await expectLater(
        DownloadManager.instance.downloadToFile('http://x/a.jpg', out),
        throwsA(isA<HttpStatusException>()),
      );

      expect(calls, 1); // 4xx vĩnh viễn → dừng ngay
    });
  });

  group('init dựng lại task từ manifest (UX-dl-02)', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    late Directory tmp;

    /// Giả lập path_provider về thư mục temp, mặc định các pref sạch.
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
      tmp = await Directory.systemTemp.createTemp('dl_init_');
      final docs = '${tmp.path}${Platform.pathSeparator}docs';
      await Directory(docs).create(recursive: true);
      mockDocumentsDir(docs);
      await StorageSettings.instance.load();
      // Khởi đầu sạch (singleton sống xuyên suốt file test).
      await DownloadManager.instance.deleteAllDownloads();
    });

    tearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    test(
      'manifest có chương → init dựng task done để màn Tải xuống còn thấy',
      () async {
        await PersistFile.writeMap('downloads', {
          'items': {'truyen-a:chap-1': 3},
          'meta': {
            'truyen-a:chap-1': {'manga': 'Truyện A', 'chapter': '1'},
          },
        });

        await DownloadManager.instance.init();

        final tasks = DownloadManager.instance.tasks;
        expect(tasks.length, 1);
        expect(tasks.first.key, 'truyen-a:chap-1');
        expect(tasks.first.mangaTitle, 'Truyện A');
        expect(tasks.first.status, DownloadStatus.done);
        // Đã tải đủ → progress bằng total, không nằm trong _pending để tải lại.
        expect(tasks.first.progress, 3);
        expect(tasks.first.total, 3);
        expect(
          DownloadManager.instance.isDownloaded('truyen-a', 'chap-1'),
          isTrue,
        );
      },
    );

    test('manifest rỗng → init không dựng task thừa', () async {
      await DownloadManager.instance.init();
      expect(DownloadManager.instance.tasks, isEmpty);
    });

    test(
      'key hỏng trong manifest → init bỏ qua, không dựng task vô nghĩa',
      () async {
        await PersistFile.writeMap('downloads', {
          'items': {'key-khong-hai-cham': 3},
          'meta': <String, dynamic>{},
        });

        await DownloadManager.instance.init();
        expect(DownloadManager.instance.tasks, isEmpty);
      },
    );
  });
}

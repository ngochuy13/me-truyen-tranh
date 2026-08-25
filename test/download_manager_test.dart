import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/services/download/download_manager.dart';
import 'package:me_truyen_tranh/services/source/image_headers.dart';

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
}

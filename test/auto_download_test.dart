import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/services/download/auto_download.dart';

/// "Tự tải chương khi đọc" — phần **quyết định** thuần (chọn đúng batch chương
/// chưa tải) + bật/tắt nhớ lựa chọn + gating WiFi. Việc gắn vào hàng đợi
/// DownloadManager và tải ảnh thật là phần tích hợp đã có sẵn, không test qua
/// mạng thật ở đây.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AutoDownloadService.instance.resetForTest();
  });

  group('pickBatch', () {
    List<Chapter> chapters(int n) => [
      for (var i = 1; i <= n; i++) Chapter(id: 'm/c$i', number: '$i'),
    ];

    test('lấy tối đa batchSize (10) chương chưa tải, từ đầu', () {
      final picked = AutoDownloadService.pickBatch(
        chapters(15),
        isPending: (_) => false,
      );
      expect(picked.map((c) => c.number), [
        '1',
        '2',
        '3',
        '4',
        '5',
        '6',
        '7',
        '8',
        '9',
        '10',
      ]);
    });

    test('chương chưa tải ít hơn batchSize thì lấy hết', () {
      final picked = AutoDownloadService.pickBatch(
        chapters(3),
        isPending: (_) => false,
      );
      expect(picked.length, 3);
    });

    test('bỏ qua chương đã tải/đang xếp hàng', () {
      final picked = AutoDownloadService.pickBatch(
        chapters(5),
        isPending: (c) => c.id == 'm/c2' || c.id == 'm/c4',
      );
      expect(picked.map((c) => c.number), ['1', '3', '5']);
    });

    test('hết chương thì trả rỗng', () {
      final picked = AutoDownloadService.pickBatch(
        chapters(5),
        isPending: (_) => true,
      );
      expect(picked, isEmpty);
    });
  });

  test('mặc định là bật', () {
    expect(AutoDownloadService.instance.enabled.value, isTrue);
  });

  test('setEnabled(false) ghi nhớ và tắt', () async {
    await AutoDownloadService.instance.setEnabled(false);
    expect(AutoDownloadService.instance.enabled.value, isFalse);
    // Ghi thành công vào prefs — mở lại app cùng prefs sẽ đọc được "đã tắt".
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('auto_download_enabled'), isFalse);
  });
}

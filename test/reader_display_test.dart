import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:me_truyen_tranh/services/reader/reader_display.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('mặc định: nền đen, khớp ngang, không khe trang', () {
    final d = ReaderDisplayStore.instance.display.value;
    expect(d.backgroundId, 'black');
    expect(d.fit, ReaderFit.width);
    expect(d.gap, ReaderDisplay.defaultGap);
  });

  test('copyWith đổi từng trường, giữ nguyên phần còn lại', () {
    final base = ReaderDisplayStore.instance.display.value;
    final next = base.copyWith(gap: 8, fit: ReaderFit.screen);
    expect(next.gap, 8);
    expect(next.fit, ReaderFit.screen);
    expect(next.backgroundId, base.backgroundId);
  });

  test('load khôi phục lựa chọn đã lưu', () async {
    // Ghi thẳng vào prefs đúng định dạng store dùng (backgroundId|fit|gap) —
    // tránh phụ thuộc thứ tự fire-and-forget của `set`.
    SharedPreferences.setMockInitialValues({
      'reader_display': 'sepia|screen|12',
    });
    await ReaderDisplayStore.instance.load();
    final d = ReaderDisplayStore.instance.display.value;
    expect(d.backgroundId, 'sepia');
    expect(d.fit, ReaderFit.screen);
    expect(d.gap, 12);
  });

  test('load id nền không còn trong bảng thì giữ mặc định đen', () async {
    SharedPreferences.setMockInitialValues({
      'reader_display': 'khong-ton-tai|width|0',
    });
    final fresh = ReaderDisplayStore.instance;
    await fresh.load();
    expect(fresh.display.value.backgroundId, 'black');
  });
}

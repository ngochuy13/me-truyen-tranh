import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/services/storage/view_mode.dart';
import 'package:me_truyen_tranh/utils/responsive.dart';
import 'package:me_truyen_tranh/widgets/view_mode_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues({});
    ViewModeStore.instance.mode.value = MangaViewMode.grid;
  });

  group('Breakpoints.coverColumns', () {
    // Điểm khác biệt với storyColumns của app truyện chữ: điện thoại vẫn 2 cột.
    // App truyện tranh mà mỗi hàng một bìa là phải cuộn gấp đôi.
    test('điện thoại thường được 2 cột bìa', () {
      expect(Breakpoints.coverColumns(390), 2);
      expect(Breakpoints.coverColumns(430), 2);
      expect(
        Breakpoints.storyColumns(390),
        1,
        reason: 'storyColumns giữ nguyên 1 cột — hai hàm phục vụ hai mục đích',
      );
    });

    test('màn siêu hẹp (chia đôi cửa sổ) rơi về 1 cột', () {
      expect(Breakpoints.coverColumns(360), 1);
      expect(Breakpoints.coverColumns(320), 1);
    });

    test('càng rộng càng nhiều cột, không tụt lùi', () {
      var last = 0;
      for (final w in [380.0, 720.0, 900.0, 1200.0, 1500.0, 2560.0]) {
        final c = Breakpoints.coverColumns(w);
        expect(c, greaterThanOrEqualTo(last), reason: 'tại $w');
        last = c;
      }
      expect(Breakpoints.coverColumns(2560), 6);
    });
  });

  test('ô lưới hẹp thì cao hơn tương đối', () {
    expect(
      Breakpoints.coverAspectRatio(2),
      lessThan(Breakpoints.coverAspectRatio(4)),
      reason: 'tỉ lệ nhỏ hơn = ô cao hơn so với bề rộng',
    );
  });

  group('ViewModeStore', () {
    test('mặc định là lưới bìa', () async {
      await ViewModeStore.instance.load();
      expect(ViewModeStore.instance.mode.value, MangaViewMode.grid);
    });

    test('toggle đổi qua lại và nhớ vào đĩa', () async {
      await ViewModeStore.instance.toggle();
      expect(ViewModeStore.instance.mode.value, MangaViewMode.list);

      // Mở lại app: đọc từ đĩa phải ra đúng thứ vừa chọn.
      ViewModeStore.instance.mode.value = MangaViewMode.grid;
      await ViewModeStore.instance.load();
      expect(ViewModeStore.instance.mode.value, MangaViewMode.list);
    });

    test('set trùng giá trị không báo động listener', () async {
      var fired = 0;
      void listener() => fired++;
      ViewModeStore.instance.mode.addListener(listener);
      addTearDown(() => ViewModeStore.instance.mode.removeListener(listener));

      await ViewModeStore.instance.set(MangaViewMode.grid);
      expect(fired, 0);
      await ViewModeStore.instance.set(MangaViewMode.list);
      expect(fired, 1);
    });
  });

  testWidgets('ViewModeButton vẽ bố cục SẼ nhận được, không phải đang xem', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ViewModeButton())),
    );

    // Đang ở lưới → nút mời sang danh sách.
    expect(find.byIcon(Icons.view_list_rounded), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('view-mode-button')));
    await tester.pumpAndSettle();

    expect(ViewModeStore.instance.mode.value, MangaViewMode.list);
    expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
  });
}

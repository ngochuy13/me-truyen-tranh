import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/pages/reader/reader_strip.dart';

/// Trình đọc là **dải dọc liên tục**, không phải lật ngang từng trang. Test
/// chạy ở chế độ offline (ảnh từ file thật trong thư mục tạm) nên không đụng
/// tới `CachedNetworkImage` — thứ cần path_provider, không có trong test.
void main() {
  late Directory dir;
  late List<String> pages;

  /// PNG 1x1 hợp lệ — đủ để `Image.file` giải mã thật.
  final pngBytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhf'
    'DwAChwGA60e6kgAAAABJRU5ErkJggg==',
  );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('reader_strip_');
    pages = [
      for (var i = 0; i < 12; i++)
        (await File('${dir.path}/$i.png').writeAsBytes(pngBytes)).path,
    ];
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  Future<List<int>> pumpStrip(
    WidgetTester tester, {
    int initialPage = 0,
    VoidCallback? onTap,
    VoidCallback? onScrollForward,
  }) async {
    final seen = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: ReaderStrip(
            pages: pages,
            offline: true,
            initialPage: initialPage,
            onPageChanged: seen.add,
            onTap: onTap ?? () {},
            onScrollForward: onScrollForward ?? () {},
            footer: const Text('Hết chương'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    return seen;
  }

  testWidgets('cuộn dọc, không phải PageView lật ngang', (tester) async {
    await pumpStrip(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(PageView), findsNothing);

    final list = tester.widget<ListView>(find.byType(ListView));
    expect(list.scrollDirection, Axis.vertical);
  });

  testWidgets('ảnh kín chiều ngang khung nhìn', (tester) async {
    await pumpStrip(tester);
    final viewport = tester.getSize(find.byType(ListView)).width;
    // Trang đầu luôn được dựng; bề ngang phải bằng khung nhìn, không co lại
    // thành dải hẹp giữa hai vệt đen như bản lật ngang cũ.
    final first = tester.getSize(find.byType(Image).first);
    expect(first.width, viewport);
  });

  testWidgets('cuộn xuống thì báo số trang đang đọc tăng lên', (tester) async {
    final seen = await pumpStrip(tester);
    expect(seen, isEmpty); // chưa cuộn thì chưa đổi trang

    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await tester.pump();

    expect(seen, isNotEmpty);
    expect(seen.last, greaterThan(0));
    expect(seen.last, lessThan(pages.length));
    // Chỉ báo khi thực sự đổi trang, không bắn trùng mỗi khung cuộn.
    expect(seen.toSet().length, seen.length);
  });

  testWidgets('cuộn xuống thì giấu thanh điều khiển', (tester) async {
    var hidden = 0;
    await pumpStrip(tester, onScrollForward: () => hidden++);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pump();
    expect(hidden, greaterThan(0));
  });

  testWidgets('chạm vào dải để bật/tắt thanh điều khiển', (tester) async {
    var taps = 0;
    await pumpStrip(tester, onTap: () => taps++);
    await tester.tap(find.byType(ListView));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('cuối dải là khối chuyển chương', (tester) async {
    await pumpStrip(tester);
    await tester.scrollUntilVisible(
      find.text('Hết chương'),
      600,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('Hết chương'), findsOneWidget);
  });

  testWidgets('mở lại chương thì về đúng chỗ đọc dở', (tester) async {
    await pumpStrip(tester, initialPage: 8);
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    // Không cần chính xác tới pixel (chiều cao trang chỉ ước lượng được tới
    // khi ảnh về), nhưng phải nhảy qua hẳn phần đầu chương.
    expect(position.pixels, greaterThan(0));
  });
}

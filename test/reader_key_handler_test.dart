import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/pages/reader/reader_key_handler.dart';

/// Phím tắt trình đọc: `←`/`→` đổi chương (chỉ phím nhấn sơ khởi, không lặp),
/// `↑↓`/`PageUp`/`PageDown` cuộn theo màn hình. Test ở mức widget với một
/// ListView thật — `ReaderKeyHandler` đọc `.position` của ScrollController lúc
/// gõ, nên cần scroll view gắn sẵn để `.hasClients` đúng.
void main() {
  testWidgets('mũi tên phải/trái đổi chương', (tester) async {
    var prev = 0;
    var next = 0;
    final controller = ScrollController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Focus(
            autofocus: true,
            onKeyEvent: (node, event) {
              final handled = _handler(
                controller,
                prev: () => prev++,
                next: () => next++,
              ).handleKey(event);
              return handled ? KeyEventResult.handled : KeyEventResult.ignored;
            },
            child: ListView(
              controller: controller,
              children: [for (var i = 0; i < 50; i++) SizedBox(height: 80)],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await sendKey(tester, LogicalKeyboardKey.arrowRight);
    expect(next, 1);

    await sendKey(tester, LogicalKeyboardKey.arrowLeft);
    expect(prev, 1);
  });

  testWidgets('PageDown cuộn xuống gần cả màn hình, không vượt đáy', (
    tester,
  ) async {
    final controller = ScrollController();
    final scrollableKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Focus(
            autofocus: true,
            onKeyEvent: (node, event) {
              if (event is! KeyDownEvent) return KeyEventResult.ignored;
              final handled = _handler(
                controller,
                prev: () {},
                next: () {},
              ).handleKey(event);
              return handled ? KeyEventResult.handled : KeyEventResult.ignored;
            },
            child: ListView(
              key: scrollableKey,
              controller: controller,
              children: [for (var i = 0; i < 200; i++) SizedBox(height: 80)],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final pos = tester.state<ScrollableState>(find.byType(Scrollable)).position;

    final start = pos.pixels;
    await sendKey(tester, LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    expect(pos.pixels, greaterThan(start));
    // Không vượt đáy (clamp về maxScrollExtent).
    expect(pos.pixels, lessThanOrEqualTo(pos.maxScrollExtent));

    // Cuộn lên tận đỉnh rồi PageUp không vượt 0.
    pos.jumpTo(pos.maxScrollExtent);
    await sendKey(tester, LogicalKeyboardKey.pageUp);
    await tester.pumpAndSettle();
    expect(pos.pixels, lessThan(pos.maxScrollExtent));
  });
}

ReaderKeyHandler _handler(
  ScrollController controller, {
  required VoidCallback prev,
  required VoidCallback next,
}) => ReaderKeyHandler(
  scroll: controller,
  onPrevChapter: prev,
  onNextChapter: next,
);

Future<void> sendKey(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(key);
  await tester.sendKeyUpEvent(key);
  await tester.pump();
}

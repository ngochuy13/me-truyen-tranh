import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/widgets/manga_cover.dart';

void main() {
  testWidgets('MangaCover không crash khi width là double.infinity (ô grid)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        // provider palette? MangaCover dùng context.palette qua extension —
        // cần theme context. Kiểm nhanh lỗi nếu thiếu.
        home: SizedBox(
          width: 200,
          height: 100,
          child: MangaCover(url: null, width: double.infinity, height: 100),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}

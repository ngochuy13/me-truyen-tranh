import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/theme/app_theme.dart';
import 'package:me_truyen_tranh/widgets/related_stories.dart';

/// Dòng "Cùng tác giả": hiện hàng ngang khi có dữ liệu, loại truyện hiện tại
/// khỏi danh sách, và **tự ẩn** (không ném) khi rỗng hay lỗi — dòng phụ không
/// được làm sập màn chi tiết.
///
/// Bìa để `null` có chủ đích: tránh `CachedNetworkImage.precacheImage` chạm mạng
/// trong môi trường test — chỉ đo logic hiển thị/ẩn, không đo tải ảnh.
void main() {
  Future<void> pump(WidgetTester tester, RelatedStories widget) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: widget),
      ),
    );
    await tester.pump();
  }

  const m1 = Manga(id: '1', title: 'Truyện 1');
  const m2 = Manga(id: '2', title: 'Truyện 2');
  const m3 = Manga(id: '3', title: 'Truyện 3');

  testWidgets('có dữ liệu → hiện tiêu đề + bỏ truyện đang xem (excludeId)', (
    tester,
  ) async {
    await pump(
      tester,
      RelatedStories(
        title: 'Cùng tác giả',
        load: () async => const [m1, m2, m3],
        excludeId: '2',
        onTap: (_) {},
      ),
    );
    expect(find.text('Cùng tác giả'), findsOneWidget);
    // Truyện 2 bị lọc khỏi hàng.
    expect(find.text('Truyện 2'), findsNothing);
    expect(find.text('Truyện 1'), findsOneWidget);
    expect(find.text('Truyện 3'), findsOneWidget);
  });

  testWidgets('rỗng → tự ẩn thành SizedBox.shrink, không để khoảng trống', (
    tester,
  ) async {
    await pump(
      tester,
      RelatedStories(
        title: 'Cùng tác giả',
        load: () async => const [],
        onTap: (_) {},
      ),
    );
    expect(find.text('Cùng tác giả'), findsNothing);
    expect(find.text('Truyện 1'), findsNothing);
  });

  testWidgets('lỗi (nguồn không hỗ trợ / mạng) → tự ẩn, không ném', (
    tester,
  ) async {
    await pump(
      tester,
      RelatedStories(
        title: 'Cùng tác giả',
        load: () async => throw ApiException('Máy chủ lỗi.'),
        onTap: (_) {},
      ),
    );
    expect(find.text('Cùng tác giả'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

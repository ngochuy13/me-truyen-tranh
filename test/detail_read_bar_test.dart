import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/services/storage/history_store.dart';
import 'package:me_truyen_tranh/services/storage/storage_settings.dart';
import 'package:me_truyen_tranh/theme/app_theme.dart';
import 'package:me_truyen_tranh/widgets/detail_read_bar.dart';

/// Thanh đọc ghim dưới đáy màn Chi tiết: chưa đọc → chỉ "Đọc từ đầu"; đã đọc →
/// nút "Đọc tiếp [chương]" kèm "Từ đầu"; chưa có chương → nút vô hiệu.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docs;

  const manga = Manga(id: 'm1', title: 'Truyện A');
  const mangaKhac = Manga(id: 'm2', title: 'Truyện B');
  const chapter = Chapter(id: 'c1', number: '1', title: '');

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
    docs = await Directory.systemTemp.createTemp('detail_read_bar_');
    final docsDir = '${docs.path}${Platform.pathSeparator}docs';
    await Directory(docsDir).create(recursive: true);
    mockDocumentsDir(docsDir);
    await StorageSettings.instance.load();
    HistoryStore.instance.resetForTest();
    await HistoryStore.instance.load();
  });

  tearDown(() async {
    if (await docs.exists()) await docs.delete(recursive: true);
  });

  Future<void> pumpBar(WidgetTester tester, DetailReadBar bar) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: bar),
      ),
    );
    await tester.pump();
  }

  testWidgets('chưa có lịch sử → chỉ nút "Đọc từ đầu"', (tester) async {
    await pumpBar(
      tester,
      const DetailReadBar(manga: manga, chapterCount: 5, loading: false),
    );
    expect(find.text('Đọc từ đầu'), findsOneWidget);
    expect(find.textContaining('Đọc tiếp'), findsNothing);
  });

  testWidgets('đã đọc truyện này → nút "Đọc tiếp Chương N" + "Từ đầu"', (
    tester,
  ) async {
    // record ghi file thật (dart:io) — phải bọc trong runAsync, nếu await trực
    // tiếp trong testWidgets sẽ treo vì FakeAsync không chạy IO thật.
    await tester.runAsync(
      () => HistoryStore.instance.record(manga, chapter, 0, 2),
    );
    await pumpBar(
      tester,
      const DetailReadBar(manga: manga, chapterCount: 5, loading: false),
    );
    // label("Chương 1") — chapterTitle lưu sẵn trong lịch sử.
    expect(find.text('Đọc tiếp Chương 1'), findsOneWidget);
    expect(find.text('Từ đầu'), findsOneWidget);
  });

  testWidgets('lịch sử của truyện khác → không tính là "đọc tiếp" truyện này', (
    tester,
  ) async {
    await tester.runAsync(
      () => HistoryStore.instance.record(mangaKhac, chapter, 0, 0),
    );
    await pumpBar(
      tester,
      const DetailReadBar(manga: manga, chapterCount: 5, loading: false),
    );
    expect(find.text('Đọc từ đầu'), findsOneWidget);
    expect(find.textContaining('Đọc tiếp'), findsNothing);
  });

  testWidgets('chưa có chương → nút đọc vô hiệu, không ném', (tester) async {
    await pumpBar(
      tester,
      const DetailReadBar(manga: manga, chapterCount: 0, loading: false),
    );
    final btn = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Đọc từ đầu'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(btn.onPressed, isNull);
  });
}

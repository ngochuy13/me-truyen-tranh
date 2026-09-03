import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/pages/reader_page.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/manga_api_fixture.dart';

/// ReaderPage dùng cache chương phiên đọc: chuyển Next/Prev về một chương đã
/// từng đọc trong cùng lần mở trình đọc là render ảnh ngay khỏi gọi mạng lại.
///
/// Chạy ở chế độ offline (ảnh từ file thật trong thư mục tạm) để không chạm
/// tới `CachedNetworkImage` — thứ cần path_provider và mạng, không có trong
/// test. Backend giả đếm mỗi lần `fetchChapterPages` để soi cache từ ngoài.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;
  late List<String> pages;

  final pngBytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhf'
    'DwAChwGA60e6kgAAAABJRU5ErkJggg==',
  );

  const manga = Manga(id: 'manga-1', title: 'Truyện Test');
  const chapters = [
    Chapter(id: 'c1', title: 'Chương 1', number: '1'),
    Chapter(id: 'c2', title: 'Chương 2', number: '2'),
    Chapter(id: 'c3', title: 'Chương 3', number: '3'),
  ];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tmp = await Directory.systemTemp.createTemp('reader_page_cache_');
    pages = [
      for (var i = 0; i < 8; i++)
        (await File('${tmp.path}/$i.png').writeAsBytes(pngBytes)).path,
    ];
    // path_provider trả thư mục tạm để DownloadManager/StorageSettings phân
    // giải được (manifest), và cho `flutter_cache_manager` (mặc CachedNetworkImage
    // trong reader khi không offline) có chỗ đặt cache ảnh — thiếu là nó ném
    // MissingPlatformDirectoryException.
    final docs = '${tmp.path}/docs';
    await Directory(docs).create(recursive: true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => switch (call.method) {
            'getApplicationDocumentsDirectory' => docs,
            'getApplicationSupportDirectory' => docs,
            'getTemporaryDirectory' => tmp.path,
            _ => null,
          },
        );
  });

  tearDown(() async {
    // `flutter_cache_manager` giữ mở file sqlite trong thư mục này, mà Windows
    // không cho xoá file đang mở — dọn dẹp hỏng sẽ đánh trượt một bài test đã
    // chạy đúng. Thư mục nằm trong temp của hệ điều hành nên có sót cũng không
    // đọng lại.
    try {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    } on FileSystemException {
      // Bỏ qua: dọn rác không phải điều đang được kiểm tra.
    }
  });

  Future<void> pumpReader(WidgetTester tester, MangaApi api) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReaderPage(
          api: api,
          manga: manga,
          chapters: chapters,
          initialIndex: 0,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('lần đầu vào chương phải gọi backend để lấy trang', (
    tester,
  ) async {
    final bk = _CountingBackend(pages);
    final api = MangaApi(backends: {fallbackId: bk});
    await pumpReader(tester, api);
    expect(bk.fetched, contains('c1'));
  });

  testWidgets('quay về chương đã đọc trong phiên thì không gọi backend lại', (
    tester,
  ) async {
    final bk = _CountingBackend(pages);
    final api = MangaApi(backends: {fallbackId: bk});
    await pumpReader(tester, api);

    // Sang chương 2 (gọi mạng lần đầu), rồi quay lại chương 1 — cache phiên
    // đọc phải trả ảnh ngay, không chạm backend lần nữa.
    await tester.tap(find.byTooltip('Chương sau'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(bk.fetchedOf('c2'), 1);

    await tester.tap(find.byTooltip('Chương trước'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Chương 1 vẫn chỉ được tải đúng 1 lần (lúc đầu).
    expect(bk.fetchedOf('c1'), 1);
  });
}

/// Backend ghi lại mọi lời gọi `fetchChapterPages`. Trả về các trang là file
/// PNG thật trong thư mục tạm — `ReaderPageImage` render qua `Image.file` nên
/// không chạm mạng trong test.
class _CountingBackend extends FakeBackend {
  _CountingBackend(this._pages);

  final List<String> _pages;
  final Map<String, int> _fetches = {};

  Iterable<String> get fetched => _fetches.keys;
  int fetchedOf(String id) => _fetches[id] ?? 0;

  @override
  Future<List<String>> fetchChapterPages(String chapterId) async {
    _fetches[chapterId] = (_fetches[chapterId] ?? 0) + 1;
    return _pages;
  }
}

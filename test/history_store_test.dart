import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/services/storage/history_store.dart';
import 'package:me_truyen_tranh/services/storage/persist.dart';
import 'package:me_truyen_tranh/services/storage/storage_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lịch sử đọc: load file chưa có thì rỗng, ghi nhận truyện khác nhau thì sắp
/// theo lần đọc gần nhất, và ghi đè đúng khi cùng một truyện được đọc lại.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  const mangaA = Manga(id: 'manga-a', title: 'Truyện A');
  const mangaB = Manga(id: 'manga-b', title: 'Truyện B');
  const chapter1 = Chapter(id: 'chap-1', number: '1', title: 'Chương Mở Đầu');
  const chapter2 = Chapter(id: 'chap-2', number: '2', title: 'Chương Giữa');

  /// Giả lập path_provider về thư mục temp để test không chạm đĩa thật.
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
    tmp = await Directory.systemTemp.createTemp('history_store_');
    final docs = '${tmp.path}${Platform.pathSeparator}docs';
    await Directory(docs).create(recursive: true);
    mockDocumentsDir(docs);
    // Singleton giữ thư mục của case trước -> nạp lại để đứng trên thư mục tạm
    // của chính nó (PersistFile giờ quy root JSON qua StorageSettings).
    await StorageSettings.instance.load();
    HistoryStore.instance.resetForTest();
    await HistoryStore.instance.load();
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('load file chưa có → loaded và entries rỗng, không ném', () {
    expect(HistoryStore.instance.loaded, isTrue);
    expect(HistoryStore.instance.entries, isEmpty);
  });

  test('record 2 truyện khác → cả 2 có mặt, mục ghi sau đứng trước', () async {
    final store = HistoryStore.instance;
    await store.record(mangaA, chapter1, 0, 3);
    // Đảm bảo lastRead của mục sau chắc chắn lớn hơn mục trước.
    await Future<void>.delayed(const Duration(milliseconds: 1));
    await store.record(mangaB, chapter2, 1, 5);

    final entries = store.entries;
    expect(entries, hasLength(2));
    expect(entries.first.mangaId, 'manga-b');
    expect(entries.last.mangaId, 'manga-a');
    expect(entries.first.chapterTitle, 'Chương Giữa');
    expect(entries.first.pageIndex, 5);
  });

  test(
    'record lại cùng mangaId → ghi đè, chỉ còn 1 mục với giá trị mới',
    () async {
      final store = HistoryStore.instance;
      await store.record(mangaA, chapter1, 0, 3);
      await Future<void>.delayed(const Duration(milliseconds: 1));
      await store.record(mangaA, chapter2, 1, 7);

      final entries = store.entries;
      expect(entries, hasLength(1));
      expect(entries.single.mangaId, 'manga-a');
      expect(entries.single.chapterId, 'chap-2');
      expect(entries.single.chapterTitle, 'Chương Giữa');
      expect(entries.single.pageIndex, 7);
    },
  );

  test('persist: file ghi thật, reset + load lại khôi phục từ đĩa', () async {
    final store = HistoryStore.instance;
    await store.record(mangaA, chapter1, 0, 3);

    // File history.json tồn tại và decode được.
    final file = File(await PersistFile.fileFor('history'));
    expect(await file.exists(), isTrue);
    final raw = jsonDecode(await file.readAsString()) as Map;
    expect((raw['items'] as List), hasLength(1));

    // Singleton reset về chưa load → load lại phải đọc lại từ đĩa.
    store.resetForTest();
    expect(store.loaded, isFalse);
    await store.load();

    expect(store.loaded, isTrue);
    expect(store.entries, hasLength(1));
    expect(store.entries.single.mangaId, 'manga-a');
    expect(store.entries.single.pageIndex, 3);
  });

  test('Chapter.label được dùng cho chapterTitle khi title có sẵn', () async {
    final store = HistoryStore.instance;
    // Title trần chỉ có số → label phải thêm tiền tố "Chương".
    const plain = Chapter(id: 'chap-9', number: '9', title: '');
    await store.record(mangaB, plain, 8, 2);

    expect(store.entries.single.chapterTitle, 'Chương 9');
  });

  test('sourceId lưu kèm mục lịch sử và khôi phục từ đĩa', () async {
    final store = HistoryStore.instance;
    await store.record(mangaA, chapter1, 0, 3, sourceId: 'truyenqq');
    expect(store.entries.single.sourceId, 'truyenqq');

    // Persist rồi reset + load lại phải giữ được nguồn.
    store.resetForTest();
    await store.load();
    expect(store.entries.single.sourceId, 'truyenqq');
  });

  test(
    'record không truyền sourceId → sourceId null (mục cũ không vỡ)',
    () async {
      final store = HistoryStore.instance;
      await store.record(mangaA, chapter1, 0, 3);
      expect(store.entries.single.sourceId, isNull);
    },
  );
}

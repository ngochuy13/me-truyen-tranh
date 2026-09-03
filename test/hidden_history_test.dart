import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/services/storage/history_store.dart';
import 'package:me_truyen_tranh/services/storage/storage_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ẩn thay cho xoá: "Tiếp tục đọc" là lịch sử, lỡ mở thử một chương là dính vào
/// đó mãi. Xoá hẳn thì máy kia dựng truyện đó dậy ở vòng đồng bộ sau — nên phải
/// là *ẩn có dấu thời gian*, và chỗ đọc dở luôn lấy lại được.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  const mangaA = Manga(id: 'manga-a', title: 'Truyện A');
  const mangaB = Manga(id: 'manga-b', title: 'Truyện B');
  const chapter1 = Chapter(id: 'chap-1', number: '1', title: 'Chương Mở Đầu');
  const chapter2 = Chapter(id: 'chap-2', number: '2', title: 'Chương Giữa');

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
    tmp = await Directory.systemTemp.createTemp('hidden_history_');
    final docs = '${tmp.path}${Platform.pathSeparator}docs';
    await Directory(docs).create(recursive: true);
    mockDocumentsDir(docs);
    await StorageSettings.instance.load();
    HistoryStore.instance.resetForTest();
    await HistoryStore.instance.load();
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  final store = HistoryStore.instance;

  test('ẩn → rời danh sách nhưng chỗ đọc dở còn nguyên', () async {
    await store.record(mangaA, chapter2, 1, 7);

    expect(await store.setHidden(mangaA.id, true), isTrue);

    expect(store.entries, isEmpty);
    expect(store.hiddenCount, 1);
    expect(store.hiddenEntries.single.mangaId, mangaA.id);
    expect(store.allEntries.single.pageIndex, 7);
    expect(store.byId(mangaA.id)?.chapterId, chapter2.id);
  });

  test('hiện lại → quay về danh sách', () async {
    await store.record(mangaA, chapter1, 0, 0);
    await store.setHidden(mangaA.id, true);

    expect(await store.setHidden(mangaA.id, false), isTrue);
    expect(store.entries, hasLength(1));
    expect(store.hiddenCount, 0);
  });

  test('ẩn truyện không có trong kho / ẩn hai lần → không đổi gì', () async {
    await store.record(mangaA, chapter1, 0, 0);

    expect(await store.setHidden('không-có', true), isFalse);
    await store.setHidden(mangaA.id, true);
    expect(await store.setHidden(mangaA.id, true), isFalse);
  });

  test('chấm đỏ "chương mới" không đếm truyện đã ẩn', () async {
    await store.record(mangaA, chapter1, 0, 0, totalChapters: 10);
    await store.noteLatest(mangaA.id, 14);
    expect(store.freshCount, 1);

    await store.setHidden(mangaA.id, true);

    expect(store.allEntries.single.freshChapters, 4);
    expect(store.freshCount, 0);
  });

  test('lượt soát chương mới bỏ qua truyện đã ẩn', () async {
    await store.record(mangaA, chapter1, 0, 0);
    await store.record(mangaB, chapter1, 0, 0);
    await store.setHidden(mangaA.id, true);

    final due = store.dueForCheck(ttl: const Duration(hours: 1));
    expect(due.map((e) => e.mangaId), [mangaB.id]);
  });

  test('đọc lại truyện đã ẩn → tự hiện lại', () async {
    await store.record(mangaA, chapter1, 0, 0);
    await store.setHidden(mangaA.id, true);

    await store.record(mangaA, chapter2, 1, 3);

    expect(store.hiddenCount, 0);
    expect(store.entries.single.pageIndex, 3);
  });

  test('máy kia ẩn → máy này ẩn theo, tiến độ vẫn tiến', () async {
    await store.record(mangaA, chapter1, 0, 1);
    final local = store.byId(mangaA.id)!;

    // Gói từ máy kia: đọc xa hơn *và* đã giấu truyện này.
    final remote = HistoryEntry.fromStore({
      ...local.toStore(),
      'pageIndex': 9,
      'lastRead': local.lastRead
          .add(const Duration(minutes: 5))
          .toIso8601String(),
      'hidden': true,
      'hiddenAt': DateTime.now().millisecondsSinceEpoch + 1000,
    });

    expect(store.merge(remote), isTrue);

    // Hai trục độc lập: cờ giấu theo máy kia, chỗ đọc dở cũng theo máy kia.
    expect(store.hiddenCount, 1);
    expect(store.allEntries.single.pageIndex, 9);
  });

  test('vừa hiện lại ở máy này → gói cũ của máy kia không giấu lại', () async {
    await store.record(mangaA, chapter1, 0, 0);
    await store.setHidden(mangaA.id, true);
    // Bản máy kia chụp lúc còn đang giấu.
    final stale = HistoryEntry.fromStore(store.byId(mangaA.id)!.toStore());
    await store.setHidden(mangaA.id, false);

    expect(store.merge(stale), isFalse);
    expect(store.hiddenCount, 0);
    expect(store.entries, hasLength(1));
  });

  test(
    'gói của bản app cũ (không có dấu giấu) không lộ lại truyện đã ẩn',
    () async {
      await store.record(mangaA, chapter1, 0, 0);
      final old = store.byId(mangaA.id)!.toStore()
        ..remove('hidden')
        ..remove('hiddenAt');
      await store.setHidden(mangaA.id, true);

      // Hoà dấu (bản cũ dấu 0 < dấu local) → giữ nguyên trạng thái giấu.
      store.merge(HistoryEntry.fromStore(old));

      expect(store.hiddenCount, 1);
      expect(store.entries, isEmpty);
    },
  );
}

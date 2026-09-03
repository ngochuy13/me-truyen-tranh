import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/services/new_chapters.dart';
import 'package:me_truyen_tranh/services/storage/history_store.dart';
import 'package:me_truyen_tranh/services/storage/storage_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App biết người dùng đọc tới chương nào nhưng **không bao giờ tự biết truyện
/// đã dài thêm** — phải đi hỏi lại nguồn. Hai điều phải đúng: chỉ báo phần *vừa
/// ra* (không phải phần đọc chưa tới), và không bao giờ báo bừa khi chưa có mốc
/// để trừ.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  const mangaA = Manga(id: 'manga-a', title: 'Truyện A');
  const mangaB = Manga(id: 'manga-b', title: 'Truyện B');
  const chapter1 = Chapter(id: 'chap-1', number: '1', title: 'Chương Mở Đầu');

  void mockDocumentsDir(String path) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async =>
              call.method == 'getApplicationDocumentsDirectory' ? path : null,
        );
  }

  final store = HistoryStore.instance;

  /// Đọc chương của [manga] khi truyện đang có [total] chương.
  Future<void> read(Manga manga, {required int total}) =>
      store.record(manga, chapter1, 0, 0, totalChapters: total);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tmp = await Directory.systemTemp.createTemp('new_chapters_');
    final docs = '${tmp.path}${Platform.pathSeparator}docs';
    await Directory(docs).create(recursive: true);
    mockDocumentsDir(docs);
    await StorageSettings.instance.load();
    store.resetForTest();
    await store.load();
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  group('mốc "đã thấy tới đâu"', () {
    test('đọc xong thì mốc bằng số chương lúc đó, chưa có gì mới', () async {
      await read(mangaA, total: 100);
      final e = store.entries.single;
      expect(e.seenLatest, 100);
      expect(e.freshChapters, 0);
    });

    test('nguồn không cho số chương thì giữ mốc cũ', () async {
      // Nếu để mốc tụt về 0, lượt soát sau phải dựng lại mốc từ đầu và im lặng
      // mất một vòng — chương ra trong lúc đó không ai báo.
      await read(mangaA, total: 100);
      await read(mangaA, total: 0);
      expect(store.entries.single.seenLatest, 100);
    });

    test('chưa có mốc thì không bao giờ báo chương mới', () async {
      await read(mangaA, total: 0);
      expect(store.entries.single.freshChapters, 0);
    });

    test('mốc sống sót qua một lượt đọc lại từ đĩa', () async {
      await read(mangaA, total: 100);
      await store.noteLatest(mangaA.id, 103);

      store.resetForTest();
      await store.load();
      expect(store.entries.single.freshChapters, 3);
    });
  });

  group('ghi kết quả hỏi nguồn', () {
    test('lần đầu biết số chương thì lấy làm mốc, không báo', () async {
      // Không có mốc mà báo thì hoá ra báo cả những chương vốn nằm đó từ trước.
      await read(mangaA, total: 0);
      expect(await store.noteLatest(mangaA.id, 250), isFalse);
      expect(store.entries.single.seenLatest, 250);
      expect(store.entries.single.freshChapters, 0);
    });

    test('nguồn ra thêm chương thì báo đúng số vừa ra', () async {
      await read(mangaA, total: 100);
      expect(await store.noteLatest(mangaA.id, 103), isTrue);
      expect(store.entries.single.freshChapters, 3);
    });

    test('hỏi lại mà số không đổi thì thôi', () async {
      await read(mangaA, total: 100);
      expect(await store.noteLatest(mangaA.id, 100), isFalse);
      expect(store.entries.single.freshChapters, 0);
    });

    test('hỏi hụt (nguồn lỗi) không đụng vào số liệu', () async {
      await read(mangaA, total: 100);
      await store.noteLatest(mangaA.id, 103);

      expect(await store.noteLatest(mangaA.id, 0), isFalse);
      expect(store.entries.single.freshChapters, 3); // vẫn còn nguyên
      expect(store.entries.single.checkedAt, isNotNull);
    });

    test('truyện không có trong lịch sử thì bỏ qua', () async {
      expect(await store.noteLatest('lạ', 10), isFalse);
      expect(store.entries, isEmpty);
    });

    test('mở truyện ra là tắt huy hiệu, không đợi đọc xong', () async {
      await read(mangaA, total: 100);
      await store.noteLatest(mangaA.id, 103);

      await store.markSeen(mangaA.id);
      expect(store.entries.single.freshChapters, 0);
      // Vẫn nhớ đọc tới đâu — "đã thấy" không phải "đã đọc".
      expect(store.entries.single.chapterIndex, 0);
    });

    test('đọc tiếp khi đã dài thêm cũng tắt huy hiệu', () async {
      await read(mangaA, total: 100);
      await store.noteLatest(mangaA.id, 103);
      expect(store.entries.single.freshChapters, 3);

      await read(mangaA, total: 103);
      expect(store.entries.single.freshChapters, 0);
    });
  });

  group('số đếm cho chấm đỏ', () {
    test('đếm số truyện có chương mới, không phải số chương', () async {
      await read(mangaA, total: 10);
      await read(mangaB, total: 10);
      expect(store.freshCount, 0);

      await store.noteLatest(mangaA.id, 15); // +5 chương
      await store.noteLatest(mangaB.id, 11); // +1 chương
      expect(store.freshCount, 2);

      await store.markSeen(mangaA.id);
      expect(store.freshCount, 1);
    });

    test('kho báo cho người nghe mỗi lần đổi', () async {
      // Thanh điều hướng vẽ lại chấm đỏ nhờ tín hiệu này.
      var beats = 0;
      void onChange() => beats++;
      store.addListener(onChange);
      addTearDown(() => store.removeListener(onChange));

      await read(mangaA, total: 10);
      await store.noteLatest(mangaA.id, 12);
      expect(beats, 2);
    });
  });

  group('chọn mục để đi hỏi', () {
    test('bỏ mục vừa hỏi, giữ mục đã quá hạn', () async {
      await read(mangaA, total: 10);
      await read(mangaB, total: 10);

      final t0 = DateTime(2026, 1, 1, 12);
      await store.noteLatest(mangaA.id, 10, now: t0);

      const ttl = Duration(minutes: 30);
      final soon = t0.add(const Duration(minutes: 10));
      expect(store.dueForCheck(ttl: ttl, now: soon).map((e) => e.mangaId), [
        mangaB.id,
      ]);

      final later = t0.add(const Duration(minutes: 31));
      expect(
        store.dueForCheck(ttl: ttl, now: later).map((e) => e.mangaId),
        containsAll([mangaA.id, mangaB.id]),
      );
    });

    test('không hỏi quá số mục cho phép mỗi lượt', () async {
      for (var i = 0; i < 5; i++) {
        await read(Manga(id: 'm$i', title: 'Truyện $i'), total: 10);
      }
      expect(
        store.dueForCheck(ttl: const Duration(minutes: 30), limit: 2).length,
        2,
      );
    });
  });

  group('lượt soát', () {
    test('hỏi từng truyện rồi báo số truyện vừa ra chương', () async {
      await read(mangaA, total: 10);
      await read(mangaB, total: 20);

      final asked = <String>[];
      final checker = NewChapterChecker(
        store: store,
        probe: (id) async {
          asked.add(id);
          return id == mangaA.id ? 12 : 20;
        },
      );

      expect(await checker.run(), 1);
      expect(asked, containsAll([mangaA.id, mangaB.id]));
      expect(
        store.entries.firstWhere((e) => e.mangaId == mangaA.id).freshChapters,
        2,
      );
    });

    test('một nguồn chết không làm hỏng cả lượt', () async {
      await read(mangaA, total: 10);
      await read(mangaB, total: 10);

      final checker = NewChapterChecker(
        store: store,
        probe: (id) async {
          if (id == mangaA.id) throw Exception('nguồn sập');
          return 13;
        },
      );

      expect(await checker.run(), 1);
      expect(
        store.entries.firstWhere((e) => e.mangaId == mangaB.id).freshChapters,
        3,
      );
    });

    test('nguồn treo không giữ cả lượt soát lại', () async {
      await read(mangaA, total: 10);

      final checker = NewChapterChecker(
        store: store,
        probe: (_) => Future.delayed(const Duration(seconds: 30), () => 99),
        timeout: const Duration(milliseconds: 20),
      );

      expect(await checker.run(), 0);
      expect(store.entries.single.freshChapters, 0);
    });

    test('lượt sau trong hạn TTL không hỏi lại', () async {
      await read(mangaA, total: 10);

      var asked = 0;
      final checker = NewChapterChecker(
        store: store,
        probe: (_) async {
          asked++;
          return 10;
        },
      );

      await checker.run();
      await checker.run();
      expect(asked, 1);
    });

    test('không hỏi song song quá mức cho phép', () async {
      // Hàng chục nguồn khác nhau, mở tab là bắn hết một lượt — phải có trần.
      for (var i = 0; i < 6; i++) {
        await read(Manga(id: 'm$i', title: 'Truyện $i'), total: 10);
      }

      var live = 0;
      var peak = 0;
      final checker = NewChapterChecker(
        store: store,
        probe: (_) async {
          live++;
          peak = peak > live ? peak : live;
          await Future.delayed(const Duration(milliseconds: 5));
          live--;
          return 10;
        },
        concurrency: 2,
      );

      await checker.run();
      expect(peak, lessThanOrEqualTo(2));
    });

    test('lịch sử rỗng thì không hỏi gì', () async {
      var asked = 0;
      final checker = NewChapterChecker(
        store: store,
        probe: (_) async {
          asked++;
          return 1;
        },
      );
      expect(await checker.run(), 0);
      expect(asked, 0);
    });
  });
}

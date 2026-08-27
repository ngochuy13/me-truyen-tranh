import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/services/storage/library_store.dart';
import 'package:me_truyen_tranh/services/storage/persist.dart';
import 'package:me_truyen_tranh/services/storage/storage_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tủ truyện (follow): load file chưa có thì rỗng, toggle thêm/gỡ theo trạng
/// thái, nhiều truyện không trùng, và persist khôi phục đúng từ đĩa.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  // Đủ field để toStore/fromStore round-trip đúng (id, title, cover, status).
  const mangaA = Manga(id: 'manga-a', title: 'Truyện A', status: 'ongoing');
  const mangaB = Manga(
    id: 'manga-b',
    title: 'Truyện B',
    status: 'completed',
    coverUrl: 'https://example.com/b.jpg',
  );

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
    tmp = await Directory.systemTemp.createTemp('library_store_');
    final docs = '${tmp.path}${Platform.pathSeparator}docs';
    await Directory(docs).create(recursive: true);
    mockDocumentsDir(docs);
    // Singleton giữ thư mục của case trước -> nạp lại để đứng trên thư mục tạm
    // của chính nó (PersistFile giờ quy root JSON qua StorageSettings).
    await StorageSettings.instance.load();
    LibraryStore.instance.resetForTest();
    await LibraryStore.instance.load();
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('load file chưa có → loaded và items rỗng, không ném', () {
    expect(LibraryStore.instance.loaded, isTrue);
    expect(LibraryStore.instance.items, isEmpty);
  });

  test('toggle thêm rồi toggle lại → gỡ, trạng thái chuyển đổi đúng', () async {
    final store = LibraryStore.instance;

    await store.toggle(mangaA);
    expect(store.isFollowed('manga-a'), isTrue);
    expect(store.items, hasLength(1));

    await store.toggle(mangaA);
    expect(store.isFollowed('manga-a'), isFalse);
    expect(store.items, isEmpty);
  });

  test('toggle nhiều truyện → theo dõi đúng từng cái, không trùng', () async {
    final store = LibraryStore.instance;

    await store.toggle(mangaA);
    await store.toggle(mangaB);
    // Toggle lại mangaB → gỡ, chỉ còn mangaA.
    await store.toggle(mangaB);

    expect(store.isFollowed('manga-a'), isTrue);
    expect(store.isFollowed('manga-b'), isFalse);
    final ids = store.items.map((m) => m.id).toList();
    expect(ids, ['manga-a']);
    expect(ids.toSet(), hasLength(ids.length));
  });

  test(
    'persist: file ghi thật, reset + load lại khôi phục đúng danh sách',
    () async {
      final store = LibraryStore.instance;
      await store.toggle(mangaA);
      await store.toggle(mangaB);

      // File library.json tồn tại và decode được.
      final file = File(await PersistFile.fileFor('library'));
      expect(await file.exists(), isTrue);
      final raw = jsonDecode(await file.readAsString()) as Map;
      expect((raw['items'] as List), hasLength(2));

      // Singleton reset về chưa load → load lại phải đọc lại từ đĩa.
      store.resetForTest();
      expect(store.loaded, isFalse);
      await store.load();

      expect(store.loaded, isTrue);
      final restored = store.items;
      expect(restored, hasLength(2));
      // toStore/fromStore round-trip giữ đúng các field quan trọng.
      final restoredA = restored.firstWhere((m) => m.id == 'manga-a');
      expect(restoredA.title, 'Truyện A');
      expect(restoredA.status, 'ongoing');
      final restoredB = restored.firstWhere((m) => m.id == 'manga-b');
      expect(restoredB.title, 'Truyện B');
      expect(restoredB.status, 'completed');
      expect(restoredB.coverUrl, 'https://example.com/b.jpg');
    },
  );
}

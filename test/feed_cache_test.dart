import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/services/feed_cache.dart';
import 'package:me_truyen_tranh/services/storage/storage_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cache feed bền (file JSON trên đĩa) theo (nguồn, bộ lọc): ghi rồi đọc lại
/// phải lấy đủ dữ liệu, đổi nguồn/bộ lọc phải tách riêng, và clear phải xoá
/// sạch thư mục cache.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;
  final cache = FeedCache.instance;
  const filter = MangaFilter();
  const sourceId = 'mangadex';

  void mockDocumentsDir(String path) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async =>
              call.method == 'getApplicationDocumentsDirectory' ? path : null,
        );
  }

  Manga manga(String id) => Manga(
    id: id,
    title: 'Truyện $id',
    description: 'Mô tả $id',
    authors: const ['Tác giả A'],
    genres: const ['Hành động'],
    status: 'ongoing',
    coverUrl: 'https://example.com/$id.jpg',
    latestChapter: 'Chương 5',
    rating: 4.5,
    followCount: 100,
    year: 2024,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tmp = await Directory.systemTemp.createTemp('feed_cache_');
    mockDocumentsDir('${tmp.path}${Platform.pathSeparator}docs');
    await StorageSettings.instance.load();
    await cache.clear();
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('chưa có cache → read trả null', () async {
    expect(await cache.read(sourceId, filter), isNull);
  });

  test('write rồi read lại → đủ dữ liệu + fetchedAt, canRender đúng', () async {
    await cache.write(sourceId, filter, [manga('m1'), manga('m2')]);

    final feed = await cache.read(sourceId, filter);
    expect(feed, isNotNull);
    expect(feed!.canRender, isTrue);
    expect(feed.stories, hasLength(2));
    final first = feed.stories.first;
    expect(first.id, 'm1');
    expect(first.title, 'Truyện m1');
    expect(first.description, 'Mô tả m1');
    expect(first.authors, ['Tác giả A']);
    expect(first.genres, ['Hành động']);
    expect(first.status, 'ongoing');
    expect(first.coverUrl, 'https://example.com/m1.jpg');
    expect(first.latestChapter, 'Chương 5');
    expect(first.rating, 4.5);
    expect(first.followCount, 100);
    expect(first.year, 2024);
    // Mới ghi nên chưa tới hạn refresh.
    expect(feed.shouldRefresh(DateTime.now()), isFalse);
  });

  test('khác nguồn → không chung cache (tách theo sourceId)', () async {
    await cache.write(sourceId, filter, [manga('m1')]);
    expect(await cache.read('comick', filter), isNull);
    expect((await cache.read(sourceId, filter))!.stories, hasLength(1));
  });

  test('khác bộ lọc → không chung cache', () async {
    await cache.write(sourceId, filter, [manga('m1')]);
    final other = filter.copyWith(sort: MangaSort.rating);
    expect(await cache.read(sourceId, other), isNull);
  });

  test('write danh sách rỗng → không ghi (không tạo cache rỗng)', () async {
    await cache.write(sourceId, filter, const []);
    expect(await cache.read(sourceId, filter), isNull);
  });

  test('clear → xoá sạch mọi cache feed', () async {
    await cache.write(sourceId, filter, [manga('m1')]);
    await cache.write('comick', filter, [manga('c1')]);
    await cache.clear();
    expect(await cache.read(sourceId, filter), isNull);
    expect(await cache.read('comick', filter), isNull);
  });

  test('shouldRefresh đúng khi quá hạn stale', () async {
    await cache.write(sourceId, filter, [manga('m1')]);
    final feed = await cache.read(sourceId, filter);
    expect(feed, isNotNull);
    // 'stale' = 60s — thời điểm fetchedAt + 61s phải báo cần refresh.
    final future = feed!.fetchedAt.add(const Duration(seconds: 61));
    expect(feed.shouldRefresh(future), isTrue);
    expect(feed.shouldRefresh(feed.fetchedAt), isFalse);
  });
}

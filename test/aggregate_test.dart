import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/services/aggregate/active_sources.dart';
import 'package:me_truyen_tranh/services/aggregate/aggregated_manga.dart';
import 'package:me_truyen_tranh/services/aggregate/manga_merge.dart';
import 'package:me_truyen_tranh/services/feed_cache.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/source/manga_source.dart';
import 'package:me_truyen_tranh/services/source/source_backend.dart';

/// Backend giả trả `<id>-p<page>-<i>`; [fail] thì ném như site chết.
class _Pager extends SourceBackend {
  _Pager(this.id, {this.pages = 1, this.perPage = 3, this.fail = false});

  final String id;
  final int pages;
  final int perPage;
  bool fail;
  int calls = 0;

  @override
  String? get referer => 'https://$id.test';

  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    calls++;
    if (fail) throw Exception('site chết');
    if (page > pages) return const [];
    return [
      for (var i = 0; i < perPage; i++)
        Manga(id: '$id-p$page-$i', title: '$id-p$page-$i', authors: ['A$i']),
    ];
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async =>
      const [];
  @override
  Future<Manga> fetchMangaDetail(String id) async => Manga(id: id, title: id);
  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);
  @override
  Future<List<Chapter>> fetchChapters(String id) async => const [];
  @override
  Future<List<String>> fetchChapterPages(String chapterId) async => const [];
}

/// Backend trả đúng một truyện có tên cho trước — để soi chuyện gộp trùng.
class _Fixed extends SourceBackend {
  _Fixed(this.title);
  final String title;

  @override
  String? get referer => null;

  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async =>
      page > 1 ? const [] : [Manga(id: '$title-x', title: title)];
  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async =>
      const [];
  @override
  Future<Manga> fetchMangaDetail(String id) async => Manga(id: id, title: id);
  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);
  @override
  Future<List<Chapter>> fetchChapters(String id) async => const [];
  @override
  Future<List<String>> fetchChapterPages(String chapterId) async => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Vài id nguồn thật, **nguồn fallback đứng đầu**: `MangaApi` assert bảng
  /// tiêm phải có backend cho nguồn đang chọn lúc khởi tạo.
  final ids = <String>[
    SourceRegistry.fallback.id,
    ...SourceRegistry.supported
        .where((s) => s.id != SourceRegistry.fallback.id)
        .take(3)
        .map((s) => s.id),
  ];
  MangaSource sourceOf(String id) => SourceRegistry.byId(id);

  group('MangaMerger', () {
    Manga from(String source, String title, {List<String> authors = const ['A']}) =>
        Manga(id: '$source-id', title: title, authors: authors)
            .withOrigin(source);

    test('cùng tên ở nhiều nguồn -> một thẻ, đếm đủ nguồn', () {
      final merged = MangaMerger().take([
        from('a', 'One Piece'),
        from('b', 'One Piece'),
        from('c', 'One Piece'),
      ]);

      expect(merged, hasLength(1));
      expect(merged.single.sourceCount, 3);
      expect(merged.single.mirrors.map((m) => m.sourceId), ['b', 'c']);
    });

    test('khác dấu / khác dấu câu vẫn là một truyện', () {
      final merged = MangaMerger().take([
        from('a', 'Thám Tử Lừng Danh Conan'),
        from('b', 'tham tu lung danh conan!!!'),
      ]);

      expect(merged, hasLength(1));
    });

    test('tác giả liệt kê khác thứ tự vẫn là một truyện', () {
      final merged = MangaMerger().take([
        from('a', 'Berserk', authors: ['Miura', 'Studio Gaga']),
        from('b', 'Berserk', authors: ['Studio Gaga', 'Miura']),
      ]);

      expect(
        merged,
        hasLength(1),
        reason: 'nguồn nào cũng liệt kê một kiểu, thứ tự không phải dữ liệu',
      );
    });

    test('tác giả mâu thuẫn -> hai truyện khác nhau', () {
      final merged = MangaMerger().take([
        from('a', 'Trùng Tên', authors: ['Miura']),
        from('b', 'Trùng Tên', authors: ['Oda']),
      ]);

      expect(merged, hasLength(2));
    });

    test('nguồn ưu tiên đứng làm bản đại diện', () {
      final merged = MangaMerger(preferredSourceId: 'c').take([
        from('a', 'Naruto'),
        from('b', 'Naruto'),
        from('c', 'Naruto'),
      ]).single;

      expect(merged.sourceId, 'c', reason: 'bấm vào thẻ phải mở nguồn tin nhất');
      expect(merged.mirrors.map((m) => m.sourceId), ['a', 'b']);
    });

    test('nguồn ưu tiên không có trong nhóm -> giữ bản đầu', () {
      final merged = MangaMerger(preferredSourceId: 'zz').take([
        from('a', 'Naruto'),
        from('b', 'Naruto'),
      ]).single;

      expect(merged.sourceId, 'a');
    });

    test('truyện đã phát ở lượt trước không quay lại', () {
      final merger = MangaMerger();
      merger.take([from('a', 'Vagabond')]);

      expect(merger.take([from('b', 'Vagabond')]), isEmpty);
    });
  });

  group('MultiSourceFeed', () {
    /// Bảng tiêm luôn có nguồn fallback (assert của `MangaApi`); nguồn nào bài
    /// test không quan tâm thì cho một backend rỗng.
    MangaApi apiWith(Map<String, SourceBackend> backends) => MangaApi(
      backends: {
        if (!backends.containsKey(SourceRegistry.fallback.id))
          SourceRegistry.fallback.id: _Fixed('nền'),
        ...backends,
      },
    );

    test('trộn xen kẽ vòng tròn giữa các nguồn', () async {
      final api = apiWith({for (final id in ids) id: _Pager(id)});
      final feed = AggregatedManga(
        api: api,
        sources: [for (final id in ids) sourceOf(id)],
        preferred: null,
      ).listing(const MangaFilter());

      final batch = await feed.nextBatch();

      expect(batch.map((m) => m.sourceId).take(ids.length), ids);
      expect(batch.every((m) => m.sourceId.isNotEmpty), isTrue);
    });

    test('một nguồn chết không làm hỏng lượt gom, và được đếm', () async {
      final api = apiWith({
        ids[0]: _Pager(ids[0]),
        ids[1]: _Pager(ids[1], fail: true),
      });
      final feed = AggregatedManga(
        api: api,
        sources: [sourceOf(ids[0]), sourceOf(ids[1])],
        preferred: null,
      ).listing(const MangaFilter());

      final batch = await feed.nextBatch();

      expect(batch, isNotEmpty);
      expect(batch.every((m) => m.sourceId != ids[1]), isTrue);
      expect(feed.scope.failed, 1);
      expect(feed.scope.live, 1);
      expect(feed.scope.degraded, isTrue);
    });

    test('bản trùng giữa các nguồn gộp thành một thẻ', () async {
      final api = apiWith({
        for (final id in ids.take(3)) id: _Fixed('Solo Leveling'),
      });
      final feed = AggregatedManga(
        api: api,
        sources: [for (final id in ids.take(3)) sourceOf(id)],
        preferred: null,
      ).listing(const MangaFilter());

      final batch = await feed.nextBatch();

      expect(batch, hasLength(1));
      expect(batch.single.sourceCount, 3);
    });

    test('mỗi nguồn giữ con trỏ trang riêng, cạn đệm mới gọi trang sau', () async {
      final pager = _Pager(ids[0], pages: 2, perPage: 2);
      final api = apiWith({ids[0]: pager});
      final feed = AggregatedManga(
        api: api,
        sources: [sourceOf(ids[0])],
        preferred: null,
      ).listing(const MangaFilter());

      expect((await feed.nextBatch()).map((m) => m.title), [
        '${ids[0]}-p1-0',
        '${ids[0]}-p1-1',
      ]);
      expect((await feed.nextBatch()).map((m) => m.title), [
        '${ids[0]}-p2-0',
        '${ids[0]}-p2-1',
      ]);
      expect(await feed.nextBatch(), isEmpty);
      expect(feed.exhausted, isTrue);
    });

    test('truyện đã hiện từ cache không bị đổ lại', () async {
      final api = apiWith({ids[0]: _Fixed('Chainsaw Man')});
      final feed = AggregatedManga(
        api: api,
        sources: [sourceOf(ids[0])],
        preferred: null,
      ).listing(const MangaFilter());

      feed.skip([Manga(id: 'x', title: 'Chainsaw Man').withOrigin(ids[0])]);

      expect(await feed.nextBatch(), isEmpty);
    });

    test('nguồn chưa có backend đăng ký thì không đưa vào lượt gom', () async {
      // Chỉ tiêm backend cho nguồn đầu; nguồn thứ hai nằm trong danh sách nhưng
      // `MangaApi` sẽ ném nếu ai đó cố gọi -> phải bị loại từ đầu.
      final api = MangaApi(
        backends: {SourceRegistry.fallback.id: _Pager(SourceRegistry.fallback.id)},
      );
      final feed = AggregatedManga(
        api: api,
        sources: [sourceOf(SourceRegistry.fallback.id), sourceOf(ids[1])],
        preferred: null,
      ).listing(const MangaFilter());

      await feed.nextBatch();

      expect(feed.scope.total, 1);
      expect(feed.scope.failed, 0);
    });
  });

  group('ActiveSources', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await ActiveSources.instance.load();
    });

    test('mặc định là mọi nguồn có backend', () async {
      expect(
        ActiveSources.instance.list.length,
        SourceRegistry.supported.length,
      );
    });

    test('tắt một nguồn thì nó rời phạm vi gom, và báo cho màn đang mở', () async {
      var beats = 0;
      void listener() => beats++;
      ActiveSources.instance.addListener(listener);
      addTearDown(() => ActiveSources.instance.removeListener(listener));

      final victim = SourceRegistry.supported.first;
      final changed = await ActiveSources.instance.setHidden(victim.id, true);

      expect(changed, isTrue);
      expect(beats, 1);
      expect(
        ActiveSources.instance.list.map((s) => s.id),
        isNot(contains(victim.id)),
      );
    });

    test('bấm lại đúng trạng thái đang có thì không báo thừa', () async {
      final victim = SourceRegistry.supported.first;
      await ActiveSources.instance.setHidden(victim.id, true);
      var beats = 0;
      void listener() => beats++;
      ActiveSources.instance.addListener(listener);
      addTearDown(() => ActiveSources.instance.removeListener(listener));

      expect(await ActiveSources.instance.setHidden(victim.id, true), isFalse);
      expect(beats, 0);
    });
  });

  group('FeedCache.scopeKey', () {
    test('cùng tập nguồn -> cùng khoá, bất kể thứ tự', () {
      expect(
        FeedCache.scopeKey(['a', 'b', 'c']),
        FeedCache.scopeKey(['c', 'a', 'b']),
      );
    });

    test('bật/tắt một nguồn là đổi khoá', () {
      expect(
        FeedCache.scopeKey(['a', 'b', 'c']),
        isNot(FeedCache.scopeKey(['a', 'b'])),
      );
    });
  });
}

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import '../models/api_types.dart';
import '../models/manga.dart';
import 'storage/storage_settings.dart';

/// Dữ liệu feed đã lưu cho một (nguồn, bộ lọc).
class CachedFeed {
  final List<Manga> stories;

  /// Thời điểm snapshot trang-1 này được lấy từ nguồn.
  final DateTime fetchedAt;

  const CachedFeed({required this.stories, required this.fetchedAt});

  /// Có dữ liệu để render được ngay không.
  bool get canRender => stories.isNotEmpty;

  /// Đã quá [FeedCache.stale] từ lúc lấy — nên tải nền làm mới song song,
  /// nhưng vẫn render được từ cache.
  bool shouldRefresh(DateTime now) =>
      now.difference(fetchedAt) > FeedCache.stale;
}

/// Cache feed trang-1 theo (nguồn đang chọn, bộ lọc) xuống đĩa (file JSON),
/// đọc để render ngay khi quay lại màn Home thay vì chờ mạng.
///
/// **Khác `TtlCache`** (in-memory, mất khi đóng app): cache này bền — mở app
/// lại lần sau vẫn dùng được, đỡ kéo lại trang-1 từ mạng mỗi lần. Dùng file
/// thay SharedPreferences vì feed lên tới chục KB; để vài chục KB vào store
/// dễ phình (chỗ này cũng là model trong chu).
///
/// Hai mức tuổi:
/// - [ttlMinutes]: quá hạn này thì **không** dùng cache — tải hẳn từ mạng.
/// - [stale]: trong khoảng này thì render từ cache luôn; quá mức này vẫn render
///   nhưng tải nền làm mới song song (stale-while-revalidate).
class FeedCache {
  FeedCache._();
  static final FeedCache instance = FeedCache._();

  static const int ttlMinutes = 10;
  static const Duration stale = Duration(seconds: 60);

  /// Lấy feed đã lưu cho (nguồn đang chọn, bộ lọc, trang-1), hoặc `null` nếu
  /// chưa có / quá hạn với [ttlMinutes].
  Future<CachedFeed?> read(String sourceId, MangaFilter f) async {
    final file = await _fileFor(sourceId, f);
    if (!await file.exists()) return null;
    try {
      final raw = await file.readAsString();
      // Encode là chỗ chậm duy nhất với payload feed to — chạy trong isolate
      // riêng để không đơ UI lúc mở app render cache.
      final decoded = await Isolate.run(
        () => jsonDecode(raw) as Map<String, dynamic>,
      );
      final stories = _decodeStories(decoded['stories']);
      final fetchedAt = DateTime.tryParse(
        decoded['fetchedAt']?.toString() ?? '',
      );
      if (stories.isEmpty || fetchedAt == null) return null;
      final feed = CachedFeed(stories: stories, fetchedAt: fetchedAt);
      if (DateTime.now().difference(fetchedAt) >
          const Duration(minutes: ttlMinutes)) {
        return null; // quá hạn tuyệt đối — bỏ.
      }
      return feed;
    } catch (_) {
      // File hỏng / đang ghi dở → bỏ qua, xem như chưa có cache.
      return null;
    }
  }

  /// Ghi snapshot trang-1 cho (nguồn, bộ lọc). Lỗi ghi không ném ra ngoài —
  /// cache là cải tiến, không được làm hỏng luồng tải feed chính.
  Future<void> write(String sourceId, MangaFilter f, List<Manga> list) async {
    if (list.isEmpty) return;
    try {
      final payload = {
        'fetchedAt': DateTime.now().toIso8601String(),
        'stories': list.map(_encode).toList(),
      };
      final raw = await Isolate.run(() => jsonEncode(payload));
      final file = await _fileFor(sourceId, f);
      await file.parent.create(recursive: true);
      await file.writeAsString(raw, flush: true);
    } catch (_) {
      // Thư mục chỉ-đọc / đĩa đầy... — không được phá feed chính.
    }
  }

  /// Xoá toàn bộ cache feed — gọi khi đổi nguồn/ngôn ngữ để không trộn dữ
  /// liệu giữa các nguồn.
  Future<void> clear() async {
    try {
      final dir = await _cacheDir();
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }

  /// Khoá cache cho lượt gom **đa nguồn**, thay cho id một nguồn.
  ///
  /// Phụ thuộc đúng tập nguồn đang bật: bật/tắt một nguồn là đổi hẳn nội dung
  /// trang chủ, mà cache cũ vẫn còn hạn thì tắt nguồn xong vẫn thấy truyện của
  /// nó thêm mười phút nữa.
  ///
  /// Băm bằng FNV-1a viết tay chứ không dùng `Object.hashAll`: khoá này thành
  /// **tên file trên đĩa**, phải cho ra cùng một giá trị ở mọi phiên bản Dart,
  /// không thì mỗi lần nâng SDK là toàn bộ cache thành rác không ai dọn.
  static String scopeKey(Iterable<String> sourceIds) {
    final ids = sourceIds.toList()..sort();
    var hash = 0x811c9dc5;
    for (final unit in ids.join(',').codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xFFFFFFFF;
    }
    return 'all-${ids.length}-${hash.toRadixString(36)}';
  }

  static Future<File> _fileFor(String sourceId, MangaFilter f) async {
    final dir = await _cacheDir();
    return File(
      '${dir.path}${Platform.pathSeparator}'
      'feed_v1_${sourceId}_${f.sort.name}_${f.status.name}_${f.lang.name}.json',
    );
  }

  static Future<Directory> _cacheDir() async {
    final root = await StorageSettings.instance.effectiveRoot();
    return Directory('$root${Platform.pathSeparator}feed_cache');
  }

  static Map<String, dynamic> _encode(Manga m) => {
    'id': m.id,
    'title': m.title,
    'description': m.description,
    'authors': m.authors,
    'genres': m.genres,
    'status': m.status,
    'cover': m.coverUrl,
    'latestChapter': m.latestChapter,
    'rating': m.rating,
    'followCount': m.followCount,
    'year': m.year,
    // Nguồn gốc phải sống sót qua cache: mở lại app mà mất nó thì thẻ nào cũng
    // mở nhầm sang nguồn đang chọn, và huy hiệu "N nguồn" biến mất.
    'source': m.sourceId,
    // Đệ quy đúng một tầng — `Manga.mirrors` của các bản phụ luôn rỗng.
    'mirrors': [for (final x in m.mirrors) _encode(x)],
  };

  static List<Manga> _decodeStories(dynamic raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map>().map<Manga>(_decodeManga).toList();
  }

  static Manga _decodeManga(Map e) {
    final m = e.cast<String, dynamic>();
    return Manga(
      id: m['id']?.toString() ?? '',
      title: m['title']?.toString() ?? '',
      description: m['description']?.toString() ?? '',
      authors: _strList(m['authors']),
      genres: _strList(m['genres']),
      status: m['status']?.toString() ?? '',
      coverUrl: m['cover']?.toString(),
      latestChapter: m['latestChapter']?.toString(),
      rating: (m['rating'] as num?)?.toDouble() ?? 0,
      followCount: (m['followCount'] as num?)?.toInt() ?? 0,
      year: (m['year'] as num?)?.toInt(),
      sourceId: m['source']?.toString() ?? '',
      mirrors: [
        for (final x in (m['mirrors'] as List? ?? const []).whereType<Map>())
          _decodeManga(x),
      ],
    );
  }

  static List<String> _strList(dynamic v) {
    if (v is! List) return const [];
    return v.map((e) => e.toString()).toList();
  }
}

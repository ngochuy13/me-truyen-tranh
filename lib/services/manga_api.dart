import 'package:flutter/foundation.dart';

import '../models/api_types.dart';
import 'ttl_cache.dart';
import '../models/chapter.dart';
import '../models/manga.dart';
import 'mangadex/mangadex_source.dart';
import 'source/image_headers.dart';
import 'source/manga_source.dart';
import 'source/source_backend.dart';
import 'truyenqq/truyenqq_source.dart';

/// Facade nguồn truyện: giữ nguồn đang chọn + ngôn ngữ, chuyển tiếp mọi lời
/// gọi tới backend tương ứng. UI chỉ nói chuyện với lớp này.
class MangaApi {
  MangaApi({Map<String, SourceBackend>? backends})
    : _backends = backends ?? defaultBackends() {
    _applyImageReferer();
  }

  /// Bảng đăng ký backend thật. Key **phải** là `id` của nguồn
  /// `hasBackend: true` trong `sourceCatalog` — `source_registry_test.dart`
  /// gác cho hai bên không trôi lệch khi thêm nguồn mới.
  static Map<String, SourceBackend> defaultBackends() => {
    'mangadex': MangadexBackend(),
    'truyenqq': TruyenQQBackend(),
  };

  /// Nguồn đã có backend thật trong Flutter — các nguồn còn lại trong registry
  /// là metadata placeholder (đổi sang sẽ quay về MangaDex).
  final Map<String, SourceBackend> _backends;

  /// Id các nguồn đang có backend — điểm đọc cho test đối chiếu registry.
  Set<String> get backendIds => _backends.keys.toSet();

  /// Nguồn đang chọn — UI lắng nghe để dựng lại khi đổi nguồn.
  final ValueNotifier<MangaSource> _source = ValueNotifier(
    SourceRegistry.fallback,
  );

  /// Cache chi tiết/chương/thống kê theo `sourceId:id` để không gọi mạng lại
  /// mỗi lần rời rồi quay lại màn chi tiết. Key gồm cả nguồn — tránh trộn dữ
  /// liệu khi đổi nguồn (đổi nguồn sẽ `clear`).
  final TtlCache<String, Manga> _detailCache = TtlCache(
    ttl: const Duration(seconds: 60),
  );
  final TtlCache<String, List<Chapter>> _chaptersCache = TtlCache(
    ttl: const Duration(seconds: 60),
  );
  final TtlCache<String, (int, double)> _statsCache = TtlCache(
    ttl: const Duration(seconds: 120),
  );

  ValueListenable<MangaSource> get sourceListenable => _source;
  MangaSource get source => _source.value;

  /// Chỉ những nguồn có backend chạy thật — tránh cho chọn nguồn placeholder
  /// rồi dữ liệu lặng lẽ quay về nguồn khác.
  List<MangaSource> get sources => SourceRegistry.supported;

  /// Khôi phục nguồn đã lưu (không ghi đè).
  void restoreSource(String? id) {
    _source.value = SourceRegistry.byId(id);
    _applyImageReferer();
  }

  /// Đổi nguồn (lưu lựa chọn để lần sau mở lại giữ nguyên).
  Future<void> switchSource(MangaSource s) async {
    if (s == _source.value) return;
    _source.value = s;
    _applyImageReferer();
    _invalidateCaches();
    await SourceStore.write(s.id);
  }

  /// Xoá cache theo-nguồn khi đổi nguồn — dữ liệu cũ của nguồn trước không
  /// được trả cho nguồn mới.
  void _invalidateCaches() {
    _detailCache.clear();
    _chaptersCache.clear();
    _statsCache.clear();
  }

  /// Key cache gắn nguồn hiện tại, tránh trộn khi đổi nguồn trong vòng TTL.
  String _cacheKey(String id) => '${_source.value.id}:$id';

  /// Ngôn ngữ chương, chuyển tiếp tới mọi backend (nguồn một-ngôn-ngữ no-op).
  /// Bộ lọc ở màn Home gọi vào đây — không gọi thì `fetchChapters` vẫn kéo
  /// tiếng Việt và màn chi tiết báo "chưa có chương nào cho ngôn ngữ này".
  void setLang(MangaLang l) {
    for (final b in _backends.values) {
      b.setLang(l);
    }
  }

  SourceBackend get _backend =>
      _backends[_source.value.id] ?? _backends['mangadex']!;

  /// Referer ảnh nguồn đang chọn (MangaDex không cần → null).
  String? get imageReferer => _backends[_source.value.id]?.referer;

  void _applyImageReferer() =>
      ImageHeaders.instance.referer.value = imageReferer;

  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) =>
      _backend.fetchManga(filter, page: page);

  Future<List<Manga>> searchManga(String keyword, {int page = 1}) =>
      _backend.searchManga(keyword, page: page);

  Future<Manga> fetchMangaDetail(String id) =>
      _detailCache.get(_cacheKey(id), () => _backend.fetchMangaDetail(id));

  Future<(int, double)> fetchStats(String id) =>
      _statsCache.get(_cacheKey(id), () => _backend.fetchStats(id));

  Future<List<Chapter>> fetchChapters(String id) =>
      _chaptersCache.get(_cacheKey(id), () => _backend.fetchChapters(id));

  Future<List<String>> fetchChapterPages(String chapterId) =>
      _backend.fetchChapterPages(chapterId);
}

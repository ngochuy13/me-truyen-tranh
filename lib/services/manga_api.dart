import 'package:flutter/foundation.dart';

import '../models/api_types.dart';
import 'comick/comick_source.dart';
import 'feed_cache.dart';
import 'ttl_cache.dart';
import '../models/chapter.dart';
import '../models/manga.dart';
import 'foxtruyen/foxtruyen_source.dart';
import 'mangaball/mangaball_source.dart';
import 'mangadex/mangadex_source.dart';
import 'nettruyen/nettruyen_ar_source.dart';
import 'suicaodex/suicaodex_source.dart';
import 'nettruyen/nettruyen_gg_source.dart';
import 'source/image_headers.dart';
import 'source/manga_source.dart';
import 'source/source_backend.dart';
import 'toptruyenzone2/toptruyenzone2_source.dart';
import 'thegioitruyen/thegioitruyen_backend.dart';
import 'truyenqq/truyenqq_source.dart';
import 'truyenqqvn/truyenqqvn_source.dart';
import 'vivicomic/vivicomic_source.dart';
import 'yurineko/yurineko_source.dart';

/// Facade nguồn truyện: giữ nguồn đang chọn + ngôn ngữ, chuyển tiếp mọi lời
/// gọi tới backend tương ứng. UI chỉ nói chuyện với lớp này.
class MangaApi {
  /// [backends] chỉ dành cho test và **thay hẳn** bảng đăng ký mặc định:
  /// nguồn không có trong map sẽ ném `StateError` chứ không lặng lẽ chạy nguồn
  /// khác. Instance tiêm sẵn nên chỉ dùng cho test không quan tâm lúc dựng —
  /// muốn gác *thời điểm* dựng thì dùng [MangaApi.withFactories].
  MangaApi({@visibleForTesting Map<String, SourceBackend>? backends})
    : this._(
        backends == null
            ? defaultBackends()
            : backends.map((id, b) => MapEntry(id, () => b)),
        {...?backends},
      );

  /// Seam tiêm **factory** cho test: backend chỉ sinh ra khi `MangaApi` thật
  /// sự chạm tới nguồn đó, nên test quan sát được cả tính lười (dựng mấy lần)
  /// lẫn trạng thái truyền vào lúc dựng (ngôn ngữ hiện hành).
  @visibleForTesting
  MangaApi.withFactories(Map<String, SourceBackend Function()> factories)
    : this._(factories, {});

  /// Bảng factory bắt buộc phải có nguồn fallback — đó là nguồn được chọn
  /// ngay khi dựng, thiếu nó là `imageReferer` ném ngay trong constructor.
  MangaApi._(this._factories, this._instances)
    : assert(
        _factories.containsKey(SourceRegistry.fallback.id),
        'bảng backend phải có nguồn fallback '
        '"${SourceRegistry.fallback.id}" — nguồn đang chọn lúc khởi tạo.',
      ) {
    _applyImageReferer();
  }

  /// Bảng đăng ký backend thật — **factory, không phải instance**: mỗi backend
  /// ôm một `http.Client` sống suốt đời app, dựng sẵn cả bảng là trả giá cho
  /// những nguồn người dùng không bao giờ mở.
  ///
  /// Key **phải** là `id` của nguồn `hasBackend: true` trong `sourceCatalog` —
  /// `source_registry_test.dart` gác cho hai bên không trôi lệch khi thêm nguồn.
  static Map<String, SourceBackend Function()> defaultBackends() => {
    'mangadex': () => MangadexBackend(),
    'truyenqq': () => TruyenQQBackend(),
    'foxtruyen': () => FoxTruyenBackend(),
    'comick': () => ComickBackend(),
    'mangaball': () => MangaballBackend(),
    'suicaodex': () => SuicaodexBackend(),
    'nettruyengg': () => NetTruyenGgBackend(),
    'nettruyenar': () => NetTruyenArBackend(),
    'truyenqqvn': () => TruyenQQVnBackend(),
    'toptruyenzone2': () => TopTruyenZone2Backend(),
    'vivicomic': () => ViviComicBackend(),
    'yurineko': () => YurinekoBackend(),
    'thegioitruyen': () => ThegioitruyenBackend(),
  };

  final Map<String, SourceBackend Function()> _factories;

  /// Backend đã dựng — mỗi nguồn đúng một lần. Instance tiêm từ test được coi
  /// như đã dựng sẵn.
  final Map<String, SourceBackend> _instances;

  /// Nguồn này đã có backend đăng ký chưa.
  ///
  /// Lượt gom đa nguồn hỏi trước khi đưa một nguồn vào danh sách: danh bạ có
  /// thể khai `hasBackend` cho một nguồn mà bảng factory chưa có (hoặc test chỉ
  /// tiêm vài nguồn), và [_backendFor] thì **ném** chứ không lùi ngầm sang
  /// nguồn khác. Lọc từ đầu để con số "gom từ N nguồn" nói đúng sự thật thay vì
  /// đếm cả những nguồn chắc chắn hỏng.
  bool hasBackend(String id) => _factories.containsKey(id);

  /// Id các nguồn có backend đăng ký — điểm đọc cho test đối chiếu registry.
  @visibleForTesting
  Set<String> get backendIds => _factories.keys.toSet();

  /// Id các nguồn **đã thật sự dựng** backend — điểm đọc cho test gác tính
  /// lười (đăng ký nhiều nguồn không được phép sinh ngần ấy `http.Client`).
  @visibleForTesting
  Set<String> get builtBackendIds => _instances.keys.toSet();

  /// Nguồn đang chọn — UI lắng nghe để dựng lại khi đổi nguồn.
  final ValueNotifier<MangaSource> _source = ValueNotifier(
    SourceRegistry.fallback,
  );

  /// Ngôn ngữ nội dung hiện hành. Giữ ở đây vì backend dựng lười: nguồn được
  /// mở sau khi người dùng đổi ngôn ngữ phải nhận đúng ngôn ngữ đó lúc dựng,
  /// không quay về mặc định riêng của nó.
  MangaLang _lang = MangaLang.vi;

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

  /// Cache danh sách truyện (`fetchManga`, `searchManga`) theo
  /// `sourceId:list-or-search:filter:page` — không cache thì mỗi lần quay lại
  /// màn Home lại kéo lại trang 1 từ mạng. Danh sách biến động nhanh hơn chi
  /// tiết nên TTL ngắn (30s) để không giữ dữ liệu cũ quá lâu.
  final TtlCache<String, List<Manga>> _listCache = TtlCache(
    ttl: const Duration(seconds: 30),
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
    // Kiểm tra **trước** khi đụng vào state: gán `_source` đã bắn listener
    // (Home nạp lại ngay) nên ném từ giữa hàm sẽ để lại nguồn hiển thị mới
    // nhưng lựa chọn chưa được ghi xuống — nửa vời, khó lần ra.
    if (!_factories.containsKey(s.id)) throw _missingBackend(s.id);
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
    _listCache.clear();
    // Cache feed bền (trên đĩa) cũng phải bỏ khi đổi nguồn/ngôn ngữ — nếu
    // không lần mở sau lại render dữ liệu nguồn cũ cho nguồn mới.
    FeedCache.instance.clear();
  }

  /// Key cache gắn nguồn hiện tại, tránh trộn khi đổi nguồn trong vòng TTL.
  String _cacheKey(String id, [MangaSource? from]) => '${_idOf(from)}:$id';

  /// Key cache cho danh sách (Home / tìm kiếm): gắn nguồn, loại danh sách, đặc
  /// trưng bộ lọc/từ khoá và **trang** — hai trang khác nhau cùng một bộ lọc
  /// không được trùng key, nếu không trang 2 lại trả về dữ liệu của trang 1.
  /// Bộ lọc gồm cả lang, nên hai bộ lọc khác nhau không trộn dữ liệu.
  String _listCacheKey(MangaFilter filter, int page, [MangaSource? from]) =>
      '${_idOf(from)}:list:${filter.sort.name}:'
      '${filter.status.name}:${filter.lang.name}:$page';

  /// Key cache cho tìm kiếm theo từ khoá + trang.
  String _searchCacheKey(String keyword, int page, [MangaSource? from]) =>
      '${_idOf(from)}:search:$keyword:$page';

  /// Ngôn ngữ chương: chuyển tiếp tới **mọi** backend đã dựng (nguồn
  /// một-ngôn-ngữ no-op) và nhớ lại cho backend dựng sau. Bộ lọc ở màn Home
  /// gọi vào đây — không gọi thì `fetchChapters` vẫn kéo tiếng Việt và màn chi
  /// tiết báo "chưa có chương nào cho ngôn ngữ này".
  ///
  /// Phải xoá cache khi ngôn ngữ đổi thật: [_cacheKey] chỉ gồm `sourceId:id`,
  /// không có ngôn ngữ — không xoá thì đổi ngôn ngữ rồi mở lại truyện trong
  /// vòng TTL vẫn ra danh sách chương của ngôn ngữ cũ.
  void setLang(MangaLang l) {
    if (l == _lang) return;
    _lang = l;
    for (final b in _instances.values) {
      b.setLang(l);
    }
    _invalidateCaches();
  }

  /// Backend của nguồn đang chọn — dựng lười, cache lại, và đồng bộ ngôn ngữ
  /// hiện hành ngay lúc dựng.
  ///
  /// Thiếu backend thì ném kèm **tên nguồn**: lùi ngầm về một nguồn khác sẽ để
  /// UI hiện tên nguồn này trong khi dữ liệu về từ nguồn kia (sai nguồn im
  /// lặng). `source_registry_test.dart` gác cho nhánh này không xảy ra thật.
  SourceBackend get _backend => _backendFor(_source.value.id);

  /// Backend của **một nguồn bất kỳ** — dựng lười, cache lại, đồng bộ ngôn ngữ
  /// hiện hành ngay lúc dựng, và ghi referer ảnh của nguồn vào bảng tra chung.
  ///
  /// Ghi referer ở đây chứ không chỉ lúc đổi nguồn: trang chủ gom đa nguồn nên
  /// bìa cạnh nhau đến từ hàng chục nguồn, mỗi nguồn một referer. Nguồn nào đã
  /// trả về truyện thì backend của nó đã dựng, nên bảng chắc chắn có mặt nó
  /// trước khi bìa kịp render.
  SourceBackend _backendFor(String id) {
    final built = _instances[id];
    if (built != null) return built;
    final make = _factories[id];
    if (make == null) throw _missingBackend(id);
    final b = make()..setLang(_lang);
    _instances[id] = b;
    ImageHeaders.instance.register(id, b.referer);
    return b;
  }

  /// Id nguồn dùng cho một lời gọi: [from] nếu có, không thì nguồn đang chọn.
  String _idOf(MangaSource? from) => (from ?? _source.value).id;

  static StateError _missingBackend(String id) =>
      StateError('Chưa đăng ký backend cho nguồn "$id".');

  /// Referer ảnh của nguồn đang chọn — nguồn nào CDN không chặn hotlink thì
  /// backend trả `null` và app không gửi header.
  String? get imageReferer => _backend.referer;

  /// Nguồn đang chọn có ra được danh sách "Đọc nhiều" (sort followedCount) không.
  bool get sourceSupportsSorting => _backend.supportsSort;

  /// Nguồn [id] có sắp xếp được danh sách không.
  ///
  /// App có **hai** lời khai cho cùng một chuyện: cờ tĩnh trong danh bạ
  /// (`SourceCapabilities.sorting`) và cờ runtime của backend
  /// (`SourceBackend.supportsSort`). Lượt gom đa nguồn phải hỏi cả hai, nhưng
  /// **không dựng backend chỉ để hỏi** — pre-check cho một dải gợi ý không đáng
  /// mười mấy `http.Client`. Nguồn nào đã dựng rồi thì hỏi thêm chính nó.
  bool supportsSortOf(String id) =>
      SourceRegistry.byId(id).capabilities.sorting ||
      (_instances[id]?.supportsSort ?? false);

  /// Nguồn đang chọn có khả năng X không — UI dựa vào đây để ẩn/hiện điều
  /// khiển (lọc thể loại, cùng tác giả, ngôn ngữ…) thay vì cố bấm vào một
  /// control mà backend trả về rỗng/sai.
  SourceCapabilities get capabilities =>
      SourceRegistry.capabilitiesOf(_source.value);

  /// Backend nguồn đang chọn còn sống hay không. Bấm qua đây cho UI không cần
  /// sở hữu backend lẻ. Instance sống theo backend → đổi nguồn tự về `true`.
  ValueListenable<bool> get sourceHealthy => _backend.healthy;

  void _applyImageReferer() =>
      ImageHeaders.instance.referer.value = imageReferer;

  /// Bọc một lời gọi backend để cập nhật cờ [SourceBackend.healthy]:
  /// mọi phản hồi (kể cả 4xx/5xx, có nghĩa là host còn sống) → `true`;
  /// chỉ lỗi kết nối/timeout (không thu được phản hồi) → `false`. Không nuốt
  /// lỗi — chỉ quan sát trạng thái, ngoại lệ vẫn ném lên cho caller xử lý như
  /// trước, nên quyết định "nguồn lỗi" trong UI là lặng lẽ, không thay đổi
  /// hành vi đã có.
  Future<T> _trackHealthy<T>(
    Future<T> Function() call, {
    String? sourceId,
  }) async {
    // Cờ phải rơi vào đúng backend của lượt gọi: lượt gom đa nguồn chạy song
    // song nhiều nguồn, ghi hết vào backend "đang chọn" là nguồn đang chọn bị
    // đổ oan lỗi của nguồn khác.
    final backend = _backendFor(sourceId ?? _source.value.id);
    try {
      final result = await call();
      backend.healthy.value = true;
      return result;
    } catch (e) {
      if (e is ApiException && e.statusCode != null) {
        // Máy chủ đã phản hồi (dù là lỗi) → host còn sống.
        backend.healthy.value = true;
      } else {
        backend.healthy.value = false;
      }
      rethrow;
    }
  }

  /// Danh sách truyện. [from] chỉ định nguồn cho lượt gom đa nguồn; bỏ trống
  /// thì dùng nguồn đang chọn như trước.
  Future<List<Manga>> fetchManga(
    MangaFilter filter, {
    int page = 1,
    MangaSource? from,
  }) {
    final id = _idOf(from);
    return _listCache.get(
      _listCacheKey(filter, page, from),
      () => _trackHealthy(
        () => _backendFor(id).fetchManga(filter, page: page),
        sourceId: id,
      ),
    );
  }

  /// Feed trang-1 từ cache bền (đĩa) — render ngay khi quay lại Home.
  ///
  /// Trả `null` khi chưa có cache hoặc quá hạn tuyệt đối ([FeedCache.ttlMinutes]);
  /// còn giá trị (có thể cũ, `shouldRefresh`) thì Home render luôn. **Không**
  /// chạm vào [fetchManga]/`_listCache` — semantics cache in-memory 30s giữ
  /// nguyên cho các caller/test cũ.
  /// [scope] là khoá của **tập nguồn** đang gom (`FeedCache.scopeKey`) — trang
  /// chủ gom đa nguồn nên cache không còn thuộc về một nguồn nữa.
  Future<CachedFeed?> fetchMangaFromCache(
    MangaFilter filter, {
    required String scope,
  }) => FeedCache.instance.read(scope, filter);

  /// Ghi snapshot trang-1 xuống cache bền cho bộ lọc này — gọi sau khi tải
  /// feed mạng về để lần mở sau render nhanh hơn.
  Future<void> writeFeedCache(
    MangaFilter filter,
    List<Manga> list, {
    required String scope,
  }) => FeedCache.instance.write(scope, filter, list);

  Future<List<Manga>> searchManga(
    String keyword, {
    int page = 1,
    MangaSource? from,
  }) {
    final id = _idOf(from);
    return _listCache.get(
      _searchCacheKey(keyword, page, from),
      () => _trackHealthy(
        () => _backendFor(id).searchManga(keyword, page: page),
        sourceId: id,
      ),
    );
  }

  /// Key cache cho danh sách cùng tác giả.
  String _byAuthorCacheKey(String authorId, [MangaSource? from]) =>
      '${_idOf(from)}:author-list:$authorId';

  Future<Manga> fetchMangaDetail(String id, {MangaSource? from}) {
    final sid = _idOf(from);
    return _detailCache.get(
      _cacheKey(id, from),
      () => _trackHealthy(
        () => _backendFor(sid).fetchMangaDetail(id),
        sourceId: sid,
      ),
    );
  }

  /// Truyện cùng tác giả — cache vào `_listCache` như list/search để không kéo
  /// mạng lại mỗi lần mở truyện cùng tác giả. Backend không hỗ trợ thì ném;
  /// widget dòng phụ bọc try/catch nên màn chi tiết vẫn sống bình thường.
  Future<List<Manga>> fetchMangaByAuthor(String authorId, {MangaSource? from}) {
    final sid = _idOf(from);
    return _listCache.get(
      _byAuthorCacheKey(authorId, from),
      () => _trackHealthy(
        () => _backendFor(sid).fetchMangaByAuthor(authorId),
        sourceId: sid,
      ),
    );
  }

  Future<(int, double)> fetchStats(String id, {MangaSource? from}) {
    final sid = _idOf(from);
    return _statsCache.get(
      _cacheKey(id, from),
      () => _trackHealthy(() => _backendFor(sid).fetchStats(id), sourceId: sid),
    );
  }

  Future<List<Chapter>> fetchChapters(String id, {MangaSource? from}) {
    final sid = _idOf(from);
    return _chaptersCache.get(
      _cacheKey(id, from),
      () => _trackHealthy(
        () => _backendFor(sid).fetchChapters(id),
        sourceId: sid,
      ),
    );
  }

  Future<List<String>> fetchChapterPages(
    String chapterId, {
    MangaSource? from,
  }) {
    final sid = _idOf(from);
    return _trackHealthy(
      () => _backendFor(sid).fetchChapterPages(chapterId),
      sourceId: sid,
    );
  }
}

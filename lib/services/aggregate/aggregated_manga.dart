import '../../models/api_types.dart';
import '../manga_api.dart';
import '../source/manga_source.dart';
import 'multi_source_feed.dart';

/// Mặt tiền dựng dòng chảy truyện **đa nguồn** cho từng màn hình.
///
/// Màn hình chỉ nói "cho tôi danh sách theo bộ lọc này" / "tìm từ khoá này" —
/// chuyện nguồn nào tham gia, nguồn nào bị loại vì không hiểu bộ lọc, gộp bản
/// trùng ra sao nằm hết ở đây và ở [MultiSourceFeed].
class AggregatedManga {
  AggregatedManga({
    required this.api,
    required this.sources,
    required this.preferred,
  });

  final MangaApi api;

  /// Các nguồn đang bật (`ActiveSources.instance.list`).
  final List<MangaSource> sources;

  /// Nguồn người dùng chọn ở tab Nguồn — làm bản đại diện cho thẻ gộp.
  final MangaSource? preferred;

  /// Các nguồn thật sự gom được: đang bật **và** có backend đăng ký.
  List<MangaSource> get _usable => [
    for (final s in sources)
      if (api.hasBackend(s.id)) s,
  ];

  /// Danh sách truyện của trang chủ, gom mọi nguồn đang bật.
  MultiSourceFeed listing(MangaFilter filter) => MultiSourceFeed(
    sources: _usable,
    preferred: preferred,
    load: (source, page) {
      if (!servesFilter(source, filter)) return Future.value(null);
      return api.fetchManga(filter, page: page, from: source);
    },
  );

  /// Tìm kiếm gom mọi nguồn đang bật **có hỗ trợ tìm** — nguồn không tìm được
  /// bị loại ngay từ đầu thay vì bỏ cuộc giữa chừng, để con số "gom từ N nguồn"
  /// nói đúng sự thật.
  MultiSourceFeed search(String keyword) => MultiSourceFeed(
    sources: [
      for (final s in _usable)
        if (s.capabilities.search) s,
    ],
    preferred: preferred,
    load: (source, page) =>
        api.searchManga(keyword, page: page, from: source),
  );

  /// Có nguồn nào đang bật phục vụ được [filter] không — dùng để ẩn hẳn một
  /// dải gợi ý thay vì hiện ra rồi để trống.
  bool anyServes(MangaFilter filter) =>
      _usable.any((s) => servesFilter(s, filter));

  /// Nguồn này có phục vụ đúng [filter] không.
  ///
  /// Nguyên tắc: **nguồn nào không lọc đúng được thì bỏ khỏi lượt gom**, chứ
  /// không lặng lẽ trả danh sách chưa lọc. Người dùng chọn "Hoàn thành" mà
  /// trang chủ trộn vào truyện đang ra từ chục nguồn không hiểu bộ lọc thì bộ
  /// lọc coi như hỏng — thà hiện ít nguồn hơn và nói rõ đang gom từ mấy nguồn.
  bool servesFilter(MangaSource source, MangaFilter filter) {
    final can = source.capabilities;
    if (filter.sort != MangaSort.latestUpdated &&
        !api.supportsSortOf(source.id)) {
      return false;
    }
    if (filter.status != MangaStatus.all && !can.statusFilter) return false;
    // `both` = "ngôn ngữ nào cũng được" nên nguồn một-ngôn-ngữ vẫn hợp lệ; chỉ
    // khi người dùng đòi đúng tiếng Anh mà nguồn không đa ngữ mới phải bỏ, kẻo
    // trang chủ trả về truyện tiếng Việt cho một bộ lọc tiếng Anh.
    if (filter.lang == MangaLang.en && !can.lang) return false;
    return true;
  }
}

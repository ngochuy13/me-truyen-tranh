/// Model truyện tranh (MangaDex). Thuần dữ liệu — việc dịch JSON nằm ở mapper.
class Manga {
  final String id;
  final String title;
  final String description;
  final List<String> authors;
  final List<String> genres;
  final String status; // ongoing | completed | ...
  final String? coverUrl;
  final String? latestChapter;
  final double rating;
  final int followCount;
  final int? year;

  /// Id tác giả (UUID của MangaDex) — dùng cho dòng "Cùng tác giả".
  ///
  /// Chỉ vài nguồn REST (MangaDex) trả được; nguồn scrape để `null`. Cố tình
  /// **không** đưa vào [toStore]/[fromStore]: không cần persist, và giữ store
  /// gọn chỉ với trường render + mở lại. Nếu sau này cần lấy ra từ tủ truyện,
  /// bổ sung riêng mới làm vỡ định dạng file đang lưu.
  final String? authorId;

  const Manga({
    required this.id,
    required this.title,
    this.description = '',
    this.authors = const [],
    this.genres = const [],
    this.status = '',
    this.coverUrl,
    this.latestChapter,
    this.rating = 0,
    this.followCount = 0,
    this.year,
    this.authorId,
  });

  /// Bản gọn để lưu vào thư viện/local (chỉ trường cần render + mở lại).
  Map<String, dynamic> toStore() => {
    'id': id,
    'title': title,
    'cover': coverUrl,
    'status': status,
  };

  factory Manga.fromStore(Map<String, dynamic> m) => Manga(
    id: m['id']?.toString() ?? '',
    title: m['title']?.toString() ?? '',
    coverUrl: m['cover']?.toString(),
    status: m['status']?.toString() ?? '',
  );
}

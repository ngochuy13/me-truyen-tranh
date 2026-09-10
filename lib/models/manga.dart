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

  /// Nguồn mà **bản truyện này** đến từ. Rỗng = bản của nguồn đang chọn (đường
  /// một-nguồn cũ: màn hình đã biết nguồn nên không cần ghi lại).
  ///
  /// Do lớp gom đa nguồn gắn vào sau khi backend trả về, không phải mapper —
  /// nhờ vậy các mapper không phải biết gì về chuyện gom nguồn.
  final String sourceId;

  /// Các bản **cùng một truyện** ở nguồn khác (site clone dùng chung kho).
  /// Mỗi phần tử đã gắn [sourceId] của nó và có [mirrors] rỗng — chỉ một tầng,
  /// không đệ quy.
  final List<Manga> mirrors;

  /// Số nguồn đang có truyện này (kể cả bản đại diện) — con số trên huy hiệu.
  int get sourceCount => mirrors.length + 1;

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
    this.sourceId = '',
    this.mirrors = const [],
  });

  /// Bản sao đã gắn nguồn gốc [sourceId] và danh sách [mirrors].
  ///
  /// Chỉ hai trường này đổi được — mọi trường khác là dữ liệu của backend, sửa
  /// ở tầng gom là đang bịa.
  Manga withOrigin(String sourceId, {List<Manga> mirrors = const []}) => Manga(
    id: id,
    title: title,
    description: description,
    authors: authors,
    genres: genres,
    status: status,
    coverUrl: coverUrl,
    latestChapter: latestChapter,
    rating: rating,
    followCount: followCount,
    year: year,
    authorId: authorId,
    sourceId: sourceId,
    mirrors: mirrors,
  );

  /// Vá những trường [other] có mà bản này thiếu.
  ///
  /// Dùng khi gộp nhiều nguồn (nguồn A thiếu bìa mà nguồn B có) và khi màn chi
  /// tiết vá dữ liệu đầy đủ lên bản tóm tắt đang hiển thị. Nguồn gốc cũng chỉ
  /// **vá chỗ trống**: dữ liệu chi tiết từ backend không mang nguồn gốc, giữ
  /// nguyên vế trái thì trang vừa tải xong là mất dải chọn nguồn.
  Manga fillGapsFrom(Manga other) => Manga(
    id: id,
    title: title.isEmpty ? other.title : title,
    description: description.isEmpty ? other.description : description,
    authors: authors.isEmpty ? other.authors : authors,
    genres: genres.isEmpty ? other.genres : genres,
    status: status.isEmpty ? other.status : status,
    coverUrl: (coverUrl == null || coverUrl!.isEmpty)
        ? other.coverUrl
        : coverUrl,
    latestChapter: latestChapter ?? other.latestChapter,
    rating: rating == 0 ? other.rating : rating,
    followCount: followCount == 0 ? other.followCount : followCount,
    year: year ?? other.year,
    authorId: authorId ?? other.authorId,
    sourceId: sourceId.isEmpty ? other.sourceId : sourceId,
    mirrors: mirrors.isEmpty ? other.mirrors : mirrors,
  );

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

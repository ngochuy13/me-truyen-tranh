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
  });

  bool get hasCover => coverUrl != null && coverUrl!.isNotEmpty;

  static const Manga unknown = Manga(id: '', title: '');
}

/// Một chương của truyện.
class Chapter {
  final String id;
  final String? number; // ví dụ "12", "12.5"
  final String title;
  final String translatedLanguage;
  final DateTime? publishAt;
  final int pageCount;

  const Chapter({
    required this.id,
    this.number,
    this.title = '',
    this.translatedLanguage = 'vi',
    this.publishAt,
    this.pageCount = 0,
  });

  String get display => title.isNotEmpty ? title : (number ?? 'Chương');
}

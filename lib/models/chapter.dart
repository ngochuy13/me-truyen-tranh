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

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

  /// Nhãn hiển thị đã chuẩn hoá: **đúng một** tiền tố "Chương".
  ///
  /// Nguồn scrape (TruyenQQ) trả `title` đã kèm sẵn "Chương 12", nguồn REST
  /// (MangaDex) chỉ trả số trần "12" — nối tiền tố vô điều kiện thì ra "Chương
  /// Chương 12", bỏ hẳn thì MangaDex chỉ hiện mỗi con số. [position] là vị trí
  /// trong danh sách, dùng khi nguồn không cho biết gì cả.
  String label(int position) {
    final text = title.trim().isNotEmpty
        ? title.trim()
        : (number?.trim() ?? '');
    if (text.isEmpty) return 'Chương ${position + 1}';
    return text.toLowerCase().startsWith('chương') ? text : 'Chương $text';
  }
}

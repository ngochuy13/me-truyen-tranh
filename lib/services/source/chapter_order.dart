import '../../models/chapter.dart';

/// Sắp danh sách chương về thứ tự **cũ → mới** theo hợp đồng của
/// `SourceBackend.fetchChapters`.
///
/// Các nguồn scrape liệt kê chương mới nhất trước (TruyenQQ trả `4, 3, 2.2,
/// 2.1, 2, 1`). Để nguyên thì `chapters.first` là chương MỚI NHẤT — nút "Đọc
/// từ đầu" mở nhầm chương cuối, và trong trình đọc "Chương sau" lại lùi về
/// chương cũ.
///
/// Đảo danh sách chứ không sort theo số: "2.10" parse ra `2.1` sẽ tụt xuống
/// dưới "2.2", còn đảo thì giữ nguyên thứ tự trang gốc — kể cả những mục
/// không đánh số ("Ngoại truyện", "Phần đặc biệt") vốn không sort được.
///
/// Chỉ đảo khi dãy số **thật sự** đang giảm dần: nguồn nào liệt kê xuôi sẵn
/// (MangaDex xin `order[chapter]=asc`) thì hàm này đứng yên. Không đọc được số
/// nào để so (toàn chương không đánh số) cũng giữ nguyên — đoán mò còn tệ hơn.
List<Chapter> oldestFirst(List<Chapter> chapters) {
  if (chapters.length < 2) return chapters;
  return _looksDescending(chapters) ? chapters.reversed.toList() : chapters;
}

bool _looksDescending(List<Chapter> chapters) {
  var down = 0;
  var up = 0;
  double? previous;
  for (final chapter in chapters) {
    final value = double.tryParse(chapter.number ?? '');
    if (value == null) continue;
    if (previous != null) {
      if (value < previous) {
        down++;
      } else if (value > previous) {
        up++;
      }
    }
    previous = value;
  }
  return down > up;
}

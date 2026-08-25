import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';

/// Hợp đồng backend nguồn truyện — mỗi nguồn (MangaDex, TruyenQQ, …) triển
/// khai riêng, `MangaApi` chỉ chuyển tiếp theo nguồn đang chọn.
abstract class SourceBackend {
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1});
  Future<List<Manga>> searchManga(String keyword, {int page = 1});
  Future<Manga> fetchMangaDetail(String id);
  Future<(int, double)> fetchStats(String id);

  /// Danh sách chương theo thứ tự **cũ → mới** (`first` = chương 1).
  ///
  /// UI dựa hẳn vào thứ tự này: "Đọc từ đầu" lấy `first`, trình đọc coi
  /// `index + 1` là chương sau, và lịch sử đọc lưu theo index. Nguồn nào
  /// liệt kê ngược thì chuẩn hoá bằng `oldestFirst` (`chapter_order.dart`).
  Future<List<Chapter>> fetchChapters(String id);
  Future<List<String>> fetchChapterPages(String chapterId);
}

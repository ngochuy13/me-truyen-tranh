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
  Future<List<Chapter>> fetchChapters(String id);
  Future<List<String>> fetchChapterPages(String chapterId);
}

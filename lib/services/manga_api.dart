import '../models/api_types.dart';
import '../models/chapter.dart';
import '../models/manga.dart';
import 'mangadex/mangadex_source.dart';

/// Facade nguồn truyện: giữ nguồn đang chọn + ngôn ngữ, chuyển tiếp mọi lời
/// gọi tới backend. UI chỉ nói chuyện với lớp này.
class MangaApi {
  MangaApi({MangadexBackend? backend})
      : _backend = backend ?? MangadexBackend();

  final MangadexBackend _backend;

  MangaLang get lang => _backend.lang;

  void setLang(MangaLang l) => _backend.lang = l;

  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) =>
      _backend.fetchManga(filter, page: page);

  Future<List<Manga>> searchManga(String keyword, {int page = 1}) =>
      _backend.searchManga(keyword, page: page);

  Future<Manga> fetchMangaDetail(String id) => _backend.fetchMangaDetail(id);

  Future<(int, double)> fetchStats(String id) => _backend.fetchStats(id);

  Future<List<Chapter>> fetchChapters(String id) => _backend.fetchChapters(id);

  Future<List<String>> fetchChapterPages(String chapterId) =>
      _backend.fetchChapterPages(chapterId);
}

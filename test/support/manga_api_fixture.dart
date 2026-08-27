import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/services/source/image_headers.dart';
import 'package:me_truyen_tranh/services/source/manga_source.dart';
import 'package:me_truyen_tranh/services/source/source_backend.dart';

/// Đồ dùng chung cho các test quanh `MangaApi` — nguồn thật đang lên hàng chục,
/// mỗi file test tự dựng backend giả riêng là chỗ trôi lệch tiếp theo.

/// Nguồn app mở lúc khởi động, và một nguồn khác nó để đổi sang.
final String fallbackId = SourceRegistry.fallback.id;
final MangaSource otherSource = SourceRegistry.supported.firstWhere(
  (s) => s.id != fallbackId,
);

/// Dọn state toàn cục mà `MangaApi` chạm tới. Gọi ở đầu `main()`.
///
/// `ImageHeaders` là singleton toàn app và `switchSource` ghi xuống
/// shared_preferences: không dọn thì referer rò từ test này sang test khác và
/// test đỏ vì thiếu binding chứ không vì hành vi.
void useCleanSourceState() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ImageHeaders.instance.referer.value = null;
  });
  tearDown(() => ImageHeaders.instance.referer.value = null);
}

/// Client cho backend chỉ được hỏi `referer` — chạm mạng là test sai chỗ.
MockClient noNetworkClient() => MockClient(
  (req) async => throw StateError('không được gọi mạng: ${req.url}'),
);

/// Backend giả: ghi lại lời gọi `setLang`, đếm số lần thật sự chạm backend
/// (soi cache của `MangaApi` từ bên ngoài), referer cấu hình được. Không chạm
/// mạng — phương thức nào không đếm thì không được phép gọi.
class FakeBackend extends SourceBackend {
  FakeBackend({this.referer});

  @override
  final String? referer;

  /// Mọi lời gọi `setLang` theo thứ tự nhận được.
  final List<MangaLang> langCalls = <MangaLang>[];

  @override
  void setLang(MangaLang lang) => langCalls.add(lang);

  /// Số lần chạm backend, tách theo từng cache của `MangaApi` — chương, chi
  /// tiết và thống kê nằm ở ba `TtlCache` riêng nên phải đếm riêng.
  ({int chapters, int detail, int stats}) get fetchCounts =>
      (chapters: _chapters, detail: _detail, stats: _stats);

  /// Tổng số lời gọi `fetchManga` / `searchManga` chạm backend.
  int get listCount => _list;
  int get searchCount => _search;

  /// Lời gọi `fetchManga` / `searchManga` tách theo (lọc, trang) / (từ khoá,
  /// trang) — dùng để soi cache danh sách và phát hiện trộn trang/từ khoá.
  final Map<String, int> mangaCalls = {};
  final Map<String, int> searchCalls = {};

  int _chapters = 0;
  int _detail = 0;
  int _stats = 0;
  int _list = 0;
  int _search = 0;

  @override
  Future<List<Chapter>> fetchChapters(String id) async {
    _chapters++;
    return const <Chapter>[];
  }

  @override
  Future<Manga> fetchMangaDetail(String id) async {
    _detail++;
    return Manga(id: id, title: id);
  }

  @override
  Future<(int, double)> fetchStats(String id) async {
    _stats++;
    return (0, 0.0);
  }

  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    _list++;
    final key =
        '${filter.sort.name}:${filter.status.name}:'
        '${filter.lang.name}:$page';
    mangaCalls[key] = (mangaCalls[key] ?? 0) + 1;
    return const <Manga>[];
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    _search++;
    final key = '$keyword:$page';
    searchCalls[key] = (searchCalls[key] ?? 0) + 1;
    return const <Manga>[];
  }

  @override
  Future<List<String>> fetchChapterPages(String chapterId) =>
      throw UnimplementedError();
}

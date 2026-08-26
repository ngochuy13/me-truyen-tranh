import 'dart:convert';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;
import 'package:http/http.dart' as http;

import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../source/chapter_order.dart';
import '../source/source_backend.dart';
import 'nettruyen_parse.dart';

/// Tham số của một truyện, rút từ trang chi tiết, dùng để gọi API chương và
/// dựng URL chương. Đây là chỗ hai nguồn thật sự khác nhau: `nettruyengg` chỉ
/// cần slug, `nettruyenar` bắt buộc thêm `comicId`.
class NetTruyenComic {
  const NetTruyenComic({required this.slug, required this.apiQuery});

  /// Slug dùng dựng URL chương (`/truyen-tranh/{slug}/…`).
  final String slug;

  /// Query string đã encode cho `ChapterList`, **không** kèm dấu `?`.
  final String apiQuery;
}

/// Engine NetTruyen — `nettruyengg` và `nettruyenar` dùng chung gần hết markup
/// nên HTTP + luồng gọi nằm ở đây, selector nằm ở [NetTruyenParser]; lớp con
/// chỉ khai origin, trang danh sách, tham số API chương và cách dựng URL chương.
abstract class NetTruyenBase extends SourceBackend {
  NetTruyenBase({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  late final NetTruyenParser _parse = NetTruyenParser(origin);

  /// Origin của nguồn, **không** có dấu `/` cuối.
  String get origin;

  /// Trang danh sách truyện mới cập nhật (phân trang bằng `?page=n`).
  String get listPath;

  /// Rút tham số gọi API chương từ trang chi tiết. Thiếu tham số bắt buộc thì
  /// **ném**, không trả rỗng — im lặng ở đây là truyện 1325 chương hiện 20.
  NetTruyenComic comicRef(String id, dom.Document detail);

  /// Đường dẫn chương (phần sau `/truyen-tranh/`) từ một mục JSON của API.
  String chapterRef(NetTruyenComic comic, Map<String, dynamic> item);

  /// CDN chặn hotlink: thiếu `Referer` là ảnh 403 trắng màn. Phải là **đúng
  /// origin của nguồn này** — referer chéo nguồn (gg ↔ ar) cũng bị chặn 403.
  @override
  String get referer => '$origin/';

  /// `User-Agent: Java/1.8` (mặc định của vài client) bị chặn 403 — phải giả
  /// Chrome desktop.
  static const String _ua =
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/125.0 Safari/537.36';

  /// HTML `#nt_listchapter` chỉ render 20 chương đầu (truyện thật có tới hơn
  /// 1300) nên danh sách chương **bắt buộc** đi qua API này.
  static const String chapterApiPath =
      '/Comic/Services/ComicService.asmx/ChapterList';

  /// `/truyen-tranh/{ref}` — dùng chung cho trang chi tiết truyện lẫn trang
  /// đọc chương, khác nhau chỉ ở phần `ref`.
  static String path(String ref) => '/truyen-tranh/$ref';

  Future<String> _get(String p, {required String accept}) async {
    try {
      final res = await _client
          .get(
            Uri.parse('$origin$p'),
            headers: {'User-Agent': _ua, 'Accept': accept, 'Referer': referer},
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw ApiException(
          'Máy chủ trả về lỗi ${res.statusCode}.',
          statusCode: res.statusCode,
        );
      }
      return utf8.decode(res.bodyBytes, allowMalformed: true);
    } on ApiException {
      rethrow;
    } catch (e) {
      // Kèm lý do thật: nuốt `e` thì DNS, TLS và timeout đều ra đúng một câu.
      throw ApiException('Không tải được $origin$p: $e');
    }
  }

  Future<dom.Document> _html(String p) async =>
      parser.parse(await _get(p, accept: 'text/html,application/xhtml+xml'));

  // ------------------------------------------------------------------ Truyện

  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    final p = page < 1 ? 1 : page;
    return _parse.mangaItems(
      await _html(p > 1 ? '$listPath?page=$p' : listPath),
    );
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    final p = page < 1 ? 1 : page;
    final kw = Uri.encodeQueryComponent(keyword);
    return _parse.mangaItems(
      await _html('/tim-truyen?keyword=$kw${p > 1 ? '&page=$p' : ''}'),
    );
  }

  @override
  Future<Manga> fetchMangaDetail(String id) async =>
      _parse.mangaDetail(id, await _html(path(id)));

  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);

  // ----------------------------------------------------------------- Chương

  @override
  Future<List<Chapter>> fetchChapters(String id) async {
    final doc = await _html(path(id));
    final fromApi = await _chaptersFromApi(comicRef(id, doc));
    // Trang liệt kê chương mới nhất trước — hợp đồng `SourceBackend` là
    // cũ → mới để `first` đúng là chương 1.
    return oldestFirst(fromApi.isEmpty ? _parse.domChapters(doc) : fromApi);
  }

  /// Chương từ API. Hỏng thì trả rỗng để [fetchChapters] rơi xuống DOM —
  /// TODO(BE): DOM chỉ có 20 mục nên nhánh đó là danh sách **cụt**, cần một
  /// đường báo cho UI biết thay vì hiện 20 chương như thể đó là tất cả.
  Future<List<Chapter>> _chaptersFromApi(NetTruyenComic comic) async {
    try {
      final body = await _get(
        '$chapterApiPath?${comic.apiQuery}',
        accept: 'application/json',
      );
      final data = (jsonDecode(body) as Map<String, dynamic>)['data'];
      if (data is! List) return const [];
      return data.whereType<Map>().map((raw) {
        final item = raw.cast<String, dynamic>();
        return Chapter(
          id: chapterRef(comic, item),
          title: '${item['chapter_name'] ?? ''}'.trim(),
          number: numText(item['chapter_num']),
          pageCount: int.tryParse(numText(item['image_num'])) ?? 0,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<String>> fetchChapterPages(String chapterId) async {
    final urls = _parse.pageUrls(await _html(path(chapterId)));
    if (urls.isEmpty) {
      throw ApiException('Chương "$chapterId" không đọc được trang ảnh nào.');
    }
    return urls;
  }
}

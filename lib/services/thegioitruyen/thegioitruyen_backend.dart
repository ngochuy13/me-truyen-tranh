import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;

import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../source/chapter_order.dart';
import '../source/source_backend.dart';
import 'thegioitruyen_parser.dart';
import 'thegioitruyen_site.dart';

/// Backend Thế Giới Truyện — WordPress `tgt-*`; khác họ TruyenQQ/NetTruyen nên
/// viết riêng, không kế thừa engine chung.
///
/// Quirk đã probe:
/// - List dùng `/truyen/` (archive sạch), search `/?s=`; ảnh chương qua proxy
///   nội bộ (src HTML-encoded — `html` parser tự decode attr).
/// - Cover trên 2 host khác nhau theo ngữ cảnh → resolve theo href của trang.
/// - Chương liệt kê mới-trước → `oldestFirst`.
class ThegioitruyenBackend extends SourceBackend {
  ThegioitruyenBackend({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  static const String _origin = ThegioitruyenSite.origin;
  static const String _ua =
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/125.0 Safari/537.36';

  /// Ảnh qua proxy nội bộ origin nên referer về origin để CDN không trả 403.
  @override
  String? get referer => '$_origin/';

  Future<dom.Document> _fetchDocument(String path, {String? query}) async {
    final raw = Uri.parse('$_origin$path');
    // Không dùng `Uri.replace(queryParameters: ...)` vô điều kiện: replace với
    // queryParameters rỗng vẫn nối thêm `?` đuôi URL — WordPress coi `path?`
    // khác `path` nên trả trang chủ/archive thay vì chương (đã vấp live).
    final url = query == null
        ? raw
        : raw.replace(queryParameters: {ThegioitruyenSite.searchParam: query});
    final res = await _client
        .get(url, headers: {'User-Agent': _ua})
        .timeout(const Duration(seconds: 20));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        'Máy chủ trả về lỗi ${res.statusCode}.',
        statusCode: res.statusCode,
      );
    }
    return parser.parse(utf8.decode(res.bodyBytes, allowMalformed: true));
  }

  // -------------------------------------------------------------- Truyện

  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    final p = page < 1 ? 1 : page;
    final doc = await _fetchDocument(ThegioitruyenSite.listPage(p));
    return doc
        .querySelectorAll(TgtSelectors.card)
        .map(ThegioitruyenParser.mangaFromCard)
        .toList();
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    final p = page < 1 ? 1 : page;
    // WordPress search phân trang giữ nguyên query: `/page/N/?s=`.
    final path = p > 1 ? '/page/$p/' : ThegioitruyenSite.searchPath;
    final doc = await _fetchDocument(path, query: keyword);
    return doc
        .querySelectorAll(TgtSelectors.searchItem)
        .map(_mangaFromSearchResult)
        .toList();
  }

  Manga _mangaFromSearchResult(dom.Element item) {
    final base = Uri.parse(_origin);
    final titleA = item.querySelector(TgtSelectors.searchTitle);
    final href = titleA?.attributes['href'] ?? '';
    return Manga(
      id: ThegioitruyenParser.slugFromHref(href) ?? '',
      title: titleA?.text.trim() ?? '',
      coverUrl: ThegioitruyenParser.resolve(
        base,
        ThegioitruyenParser.coverUrl(
          item.querySelector(TgtSelectors.searchCover),
        ),
      ),
    );
  }

  @override
  Future<Manga> fetchMangaDetail(String id) async {
    final doc = await _fetchDocument(ThegioitruyenSite.bookPath(id));
    final base = Uri.parse(_origin);
    final title =
        doc.querySelector(TgtSelectors.detailTitle)?.text.trim() ?? id;
    final rawDesc =
        doc.querySelector(TgtSelectors.detailDesc)?.text.trim() ?? '';
    return Manga(
      id: id,
      title: title,
      coverUrl: ThegioitruyenParser.resolve(
        base,
        ThegioitruyenParser.coverUrl(
          doc.querySelector(TgtSelectors.detailCover),
        ),
      ),
      description: ThegioitruyenParser.cleanDescription(rawDesc),
      status: ThegioitruyenParser.statusFrom(doc),
    );
  }

  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);

  // ---------------------------------------------------------------- Chương

  @override
  Future<List<Chapter>> fetchChapters(String id) async {
    final doc = await _fetchDocument(ThegioitruyenSite.bookPath(id));
    final scraped = doc.querySelectorAll(TgtSelectors.chapterLink).map((a) {
      final href = a.attributes['href'] ?? '';
      final slug = ThegioitruyenParser.slugFromHref(href) ?? id;
      final number = ThegioitruyenParser.chapterNumber(href);
      return Chapter(
        id: '$slug/chap-$number',
        number: number,
        title:
            a.querySelector(TgtSelectors.chapterName)?.text.trim() ??
            'Chương $number',
      );
    }).toList();
    // Site liệt kê mới-trước → đảo về cũ → mới cho `first` đúng chương 1.
    return oldestFirst(scraped);
  }

  @override
  Future<List<String>> fetchChapterPages(String chapterId) async {
    final doc = await _fetchDocument(chapterPathFromId(chapterId));
    final base = Uri.parse(_origin);
    final pages = doc
        .querySelectorAll(
          '${TgtSelectors.readerPages} ${TgtSelectors.readerImg}',
        )
        .map((img) => img.attributes['src'] ?? img.attributes['data-src'] ?? '')
        .map((u) => ThegioitruyenParser.resolve(base, u))
        .whereType<String>()
        .where((u) => u.isNotEmpty && !_isPlaceholder(u))
        .toList();
    if (pages.isEmpty) {
      throw ApiException(
        'Không đọc được trang nào trên chương này.',
        statusCode: 200,
      );
    }
    return pages;
  }

  static bool _isPlaceholder(String url) {
    final lower = url.toLowerCase();
    return lower.contains('placeholder') || lower.contains('loading.svg');
  }

  /// `/truyen/<slug>/chap-<n>/` từ id `<slug>/chap-<n>`.
  static String chapterPathFromId(String id) {
    // id dạng `<slug>/chap-<n>` → strip `chap-` để ra slug.
    final parts = id.split('/');
    if (parts.length < 2) return ThegioitruyenSite.bookPath(id);
    final slug = parts[0];
    return '${ThegioitruyenSite.bookPath(slug)}chap-${parts[1]}/';
  }
}

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;

import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../source/chapter_order.dart';
import '../source/source_backend.dart';

/// Engine scrape TruyenQQ tham số hoá — mọi nguồn cùng họ (truyenqq, foxtruyen)
/// chỉ cần override **config** (mirrors/selector/cờ) là ra nguồn mới, không
/// hardcode selector theo truyenqq trong đây.
///
/// TruyenQQ liệt kê chương mới-trước + tìm kiếm không cần token; nguồn nào
/// khác đi thì override các getter tương ứng. Các phương thức có tên **không**
/// gạch dưới (`origin`, `fetchDocument`, `searchBody`) là extension point cho
/// subclass ở thư mục khác — Dart private (gạch dưới) không vượt được library.
abstract class TruyenQQBase extends SourceBackend {
  TruyenQQBase({http.Client? client, required this._mirrors})
    : _client = client ?? http.Client();

  final http.Client _client;
  final List<String> _mirrors;

  /// Domain gốc — subclass cung cấp qua [mirrors]; referer luôn origin đầu + '/'.
  String get origin => _mirrors.first;

  @override
  String get referer => '$origin/';

  /// Tên nguồn trong thông báo lỗi (đổi nguồn thì đừng đổ lỗi cho TruyenQQ).
  String get sourceLabel => 'TruyenQQ';

  static const String _ua =
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/125.0 Safari/537.36';

  // ------------------------------------------------------------- Config

  /// Đường dẫn trang danh sách truyện (không gồm số trang).
  String get listPath => '/truyen-moi-cap-nhat';

  /// Hậu tố số trang. TruyenQQ: `/trang-2`; foxtruyen override thêm `.html`.
  String listPageSuffix(int page) => page > 1 ? '/trang-$page' : '';

  /// Selector một item truyện trên trang liệt kê.
  String get itemContainer => 'ul.list_grid.grid > li';

  /// Selector tiêu đề (lấy `title` attr, fallback text) trong item liệt kê.
  String get listingTitleSelector => 'div.book_name h3 a';

  /// Selector ảnh bìa trong item liệt kê (src/data-src qua helper `src`).
  String get listingCoverSelector => 'div.book_avatar img';

  /// Selector "chương mới nhất" trong item liệt kê.
  String get listingLatestSelector => 'div.last_chapter a';

  /// Các selector tiêu đề chi tiết — thử lần lượt, fallback cuối là `id`.
  List<String> get detailTitleSelectors => const ['h1[itemprop="name"]'];

  /// Selector ảnh bìa trang chi tiết.
  String get detailCoverSelector => 'div.book_avatar img';

  /// Các selector mô tả chi tiết — thử lần lượt.
  List<String> get detailDescSelectors => const ['div.detail-content p'];

  /// Selector link chương trên trang chi tiết (dấu phẩy = nhiều selector).
  String get chapterLinkSelector => 'div.works-chapter-item a[href]';

  /// Selector ảnh trang đọc — phải scope hẹp (cấm quét cả trang).
  String get chapterPageSelector => 'div.chapter_content div.page-chapter img';

  /// Đường dẫn tìm kiếm (POST).
  String get searchPath => '/frontend/search/search';

  /// Nguồn có bắt buộc token CSRF cho search không (foxtruyen có, truyenqq không).
  bool get searchNeedsToken => false;

  /// Nguồn liệt kê chương mới-trước? `true` → chuẩn hoá `oldestFirst`.
  bool get chaptersNewestFirst => true;

  /// Selector container mỗi kết quả tìm kiếm (mục `.no_result` không có link
  /// truyện nên [searchResultLink] tự loại).
  String get searchResultContainer => 'li';

  /// Selector link truyện trong một kết quả tìm kiếm.
  String get searchResultLink => 'a[href*="truyen-tranh"]';

  /// Selector tên truyện trong kết quả tìm kiếm.
  String get searchTitleSelector => 'p.name';

  /// Selector ảnh bìa trong kết quả tìm kiếm.
  String get searchCoverSelector => 'div.search_avatar img';

  // ------------------------------------------------------------- Fetch

  /// `_fetch` mirror-loop — subclass ở library khác cần gọi (tự lấy token).
  Future<dom.Document> fetchDocument(
    String path, {
    String method = 'GET',
    String? body,
    Map<String, String>? headers,
  }) async {
    Object? lastErr;
    for (final origin in _mirrors) {
      try {
        final req = http.Request(method, Uri.parse('$origin$path'));
        req.headers.addAll({
          'User-Agent': _ua,
          'Accept': method == 'POST'
              ? 'text/html,*/*'
              : 'text/html,application/xhtml+xml',
          if (body != null) 'Content-Type': 'application/x-www-form-urlencoded',
          ...?headers,
        });
        if (body != null) req.body = body;
        final streamed = await _client
            .send(req)
            .timeout(const Duration(seconds: 20));
        final res = await http.Response.fromStream(streamed);
        if (res.statusCode < 200 || res.statusCode >= 300) {
          lastErr = ApiException(
            'Máy chủ trả về lỗi ${res.statusCode}.',
            statusCode: res.statusCode,
          );
          continue;
        }
        final htmlText = utf8.decode(res.bodyBytes, allowMalformed: true);
        return parser.parse(htmlText);
      } catch (e) {
        lastErr = e;
      }
    }
    if (lastErr is ApiException) throw lastErr;
    throw ApiException(
      'Không tải được $sourceLabel (đã thử ${_mirrors.length} mirror): '
      '$lastErr',
    );
  }

  // -------------------------------------------------------------- Truyện

  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    final p = page < 1 ? 1 : page;
    final doc = await fetchDocument('$listPath${listPageSuffix(p)}');
    return doc.querySelectorAll(itemContainer).map(_mangaFromLi).toList();
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    final doc = await fetchDocument(
      searchPath,
      method: 'POST',
      body: await searchBody(keyword),
      headers: searchHeaders,
    );
    return doc
        .querySelectorAll(searchResultContainer)
        .where((li) => li.querySelector(searchResultLink) != null)
        .map(_mangaFromSearchLi)
        .toList();
  }

  /// Header kèm request search khi nguồn cần token (foxtruyen).
  Map<String, String>? get searchHeaders => searchNeedsToken
      ? {
          'X-Requested-With': 'XMLHttpRequest',
          'Origin': origin,
          'Referer': '$origin/',
        }
      : null;

  /// Hook body search — subclass override khi cần token (tự GET homepage lấy
  /// `input#csrf-token` rồi nhét `type=0&token=` vào body).
  Future<String> searchBody(String keyword) =>
      Future.value('search=${Uri.encodeComponent(keyword)}');

  @override
  Future<Manga> fetchMangaDetail(String id) async {
    final doc = await fetchDocument('/truyen-tranh/$id');
    final base = Uri.parse(origin);
    final raw = _firstText(doc, detailDescSelectors);
    return Manga(
      id: id,
      title: _firstText(doc, detailTitleSelectors) ?? id,
      coverUrl: _resolve(base, src(doc.querySelector(detailCoverSelector))),
      description: cleanDescription(raw ?? '', id),
    );
  }

  /// Làm sạch mô tả — foxtruyen override để strip tiền tố `Title:`.
  String cleanDescription(String raw, String id) => raw;

  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);

  @override
  Future<List<Chapter>> fetchChapters(String id) async {
    final doc = await fetchDocument('/truyen-tranh/$id');
    final scraped = doc.querySelectorAll(chapterLinkSelector).map((a) {
      final text = a.text.trim();
      return Chapter(
        id: idFromHref(a.attributes['href'] ?? ''),
        title: text,
        number: chapterNumber(text),
      );
    }).toList();
    // Nguồn liệt kê mới-trước: đảo về cũ → mới để `first` đúng chương 1.
    return chaptersNewestFirst ? oldestFirst(scraped) : scraped;
  }

  @override
  Future<List<String>> fetchChapterPages(String chapterId) async {
    final doc = await fetchDocument('/truyen-tranh/$chapterId');
    final base = Uri.parse(origin);
    return doc
        .querySelectorAll(chapterPageSelector)
        .map((img) => _resolve(base, src(img)))
        .where((u) => u != null && u.isNotEmpty)
        .cast<String>()
        .toList();
  }

  // ------------------------------------------------------------- Mapping

  Manga _mangaFromLi(dom.Element li) {
    final base = Uri.parse(origin);
    final titleA = _el(li, listingTitleSelector);
    final href = titleA?.attributes['href'] ?? '';
    return Manga(
      id: idFromHref(href),
      title: _attr(titleA, 'title') ?? titleA?.text.trim() ?? '',
      coverUrl: _resolve(base, src(_el(li, listingCoverSelector))),
      latestChapter: _el(li, listingLatestSelector)?.text.trim(),
    );
  }

  Manga _mangaFromSearchLi(dom.Element li) {
    final base = Uri.parse(origin);
    final link = _el(li, searchResultLink);
    return Manga(
      id: idFromHref(link?.attributes['href'] ?? ''),
      title: _el(li, searchTitleSelector)?.text.trim() ?? '',
      coverUrl: _resolve(base, src(_el(li, searchCoverSelector))),
    );
  }

  // ------------------------------------------------------------ Helpers

  static dom.Element? _el(dom.Element el, String sel) => el.querySelector(sel);

  static String? _attr(dom.Element? el, String name) => el?.attributes[name];

  static String? _firstText(dom.Document doc, List<String> sels) {
    for (final sel in sels) {
      final t = doc.querySelector(sel)?.text.trim();
      if (t != null && t.isNotEmpty) return t;
    }
    return null;
  }

  static String? src(dom.Element? img) {
    if (img == null) return null;
    final s = img.attributes['src'] ?? '';
    if (s.trim().isNotEmpty) return s.trim();
    final ds = img.attributes['data-src'];
    return ds == null || ds.trim().isEmpty ? null : ds.trim();
  }

  /// `/truyen-tranh/xxx-123` → `xxx-123`.
  static String idFromHref(String href) {
    final h = href.trim().replaceFirst(RegExp(r'^/truyen-tranh/'), '');
    return h.startsWith('/') ? h.substring(1) : h;
  }

  /// "Chương 695" → "695"; "695" → "695".
  static String? chapterNumber(String text) =>
      RegExp(r'(\d+(?:\.\d+)?)').firstMatch(text.trim())?.group(1);

  static String? _resolve(Uri base, String? url) {
    if (url == null || url.isEmpty) return null;
    final u = url.trim();
    if (u.startsWith('http://') || u.startsWith('https://')) return u;
    if (u.startsWith('//')) return '${base.scheme}:$u';
    return base.resolve(u).toString();
  }
}

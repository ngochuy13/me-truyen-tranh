import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;

import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../source/chapter_order.dart';
import '../source/source_backend.dart';

/// Nguồn TruyenQQ — HTML scraper (engine NetTruyen-clone). Mirror theo thứ tự
/// ưu tiên; đổi domain mới rẻ hơn việc sửa đây.
class TruyenQQBackend implements SourceBackend {
  TruyenQQBackend({http.Client? client, List<String>? mirrors})
    : _client = client ?? http.Client(),
      _mirrors =
          mirrors ?? const ['https://truyenqqko.com', 'https://truyenqqno.com'];

  final http.Client _client;
  final List<String> _mirrors;

  /// Referer bắt buộc khi tải ảnh (CDN chặn hotlink).
  String get referer => '${_mirrors.first}/';

  static const String _ua =
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/125.0 Safari/537.36';

  Future<dom.Document> _fetch(
    String path, {
    String method = 'GET',
    String? body,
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
    // Kèm lý do thật: nuốt `lastErr` thì mọi sự cố (DNS, TLS, parse) đều ra
    // đúng một câu và không lần được nguyên nhân.
    throw ApiException(
      'Không tải được TruyenQQ (đã thử ${_mirrors.length} mirror): $lastErr',
    );
  }

  // ------------------------------------------------------------------ Truyện

  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    final p = page < 1 ? 1 : page;
    final doc = await _fetch('/truyen-moi-cap-nhat${p > 1 ? '/trang-$p' : ''}');
    return doc
        .querySelectorAll('ul.list_grid.grid > li')
        .map(_mangaFromLi)
        .toList();
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    final doc = await _fetch(
      '/frontend/search/search',
      method: 'POST',
      body: 'search=${Uri.encodeComponent(keyword)}',
    );
    return doc
        .querySelectorAll('li')
        .where((li) => li.querySelector('a[href*="truyen-tranh"]') != null)
        .map(_mangaFromSearchLi)
        .toList();
  }

  @override
  Future<Manga> fetchMangaDetail(String id) async {
    final doc = await _fetch('/truyen-tranh/$id');
    final base = Uri.parse(_mirrors.first);
    return Manga(
      id: id,
      title: _text(doc, 'h1[itemprop="name"]') ?? id,
      coverUrl: _resolve(base, src(_elDoc(doc, 'div.book_avatar img'))),
      description: _text(doc, 'div.detail-content p') ?? '',
    );
  }

  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);

  @override
  Future<List<Chapter>> fetchChapters(String id) async {
    final doc = await _fetch('/truyen-tranh/$id');
    final scraped = doc
        .querySelectorAll('div.works-chapter-item a[href]')
        .map((a) {
          final text = a.text.trim();
          return Chapter(
            id: idFromHref(a.attributes['href'] ?? ''),
            title: text,
            number: chapterNumber(text),
          );
        })
        .toList();
    // Trang liệt kê chương mới nhất trước — hợp đồng của SourceBackend là
    // cũ → mới, để `first` đúng là chương 1.
    return oldestFirst(scraped);
  }

  @override
  Future<List<String>> fetchChapterPages(String chapterId) async {
    final doc = await _fetch('/truyen-tranh/$chapterId');
    final base = Uri.parse(_mirrors.first);
    return doc
        .querySelectorAll('div.chapter_content div.page-chapter img')
        .map((img) => _resolve(base, src(img)))
        .where((u) => u != null && u.isNotEmpty)
        .cast<String>()
        .toList();
  }

  // ---------------------------------------------------------------- Mapping

  Manga _mangaFromLi(dom.Element li) {
    final base = Uri.parse(_mirrors.first);
    final titleA = _el(li, 'div.book_name h3 a');
    final href = titleA?.attributes['href'] ?? '';
    return Manga(
      id: idFromHref(href),
      title: _attr(titleA, 'title') ?? titleA?.text.trim() ?? '',
      coverUrl: _resolve(base, src(_el(li, 'div.book_avatar img'))),
      latestChapter: _el(li, 'div.last_chapter a')?.text.trim(),
    );
  }

  Manga _mangaFromSearchLi(dom.Element li) {
    final base = Uri.parse(_mirrors.first);
    final link = _el(li, 'a[href*="truyen-tranh"]');
    return Manga(
      id: idFromHref(link?.attributes['href'] ?? ''),
      title: _el(li, 'p.name')?.text.trim() ?? '',
      coverUrl: _resolve(base, src(_el(li, 'div.search_avatar img'))),
    );
  }

  // ---------------------------------------------------------------- Helpers

  static dom.Element? _elDoc(dom.Document doc, String sel) =>
      doc.querySelector(sel);
  static dom.Element? _el(dom.Element el, String sel) => el.querySelector(sel);

  static String? _attr(dom.Element? el, String name) => el?.attributes[name];

  static String? _text(dom.Document doc, String sel) {
    final t = doc.querySelector(sel)?.text.trim();
    return (t == null || t.isEmpty) ? null : t;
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

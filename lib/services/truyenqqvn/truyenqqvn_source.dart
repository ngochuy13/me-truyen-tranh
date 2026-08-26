import 'dart:convert';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;
import 'package:http/http.dart' as http;

import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../source/chapter_order.dart';
import '../source/source_backend.dart';

/// Nguồn TruyenQQ.vn (`truyenqq.com.vn`) — engine **khác hẳn** TruyenQQ.
/// KHÔNG tái dùng `TruyenQQBackend`/mirrors: URL `/{slug}` +
/// `/{slug}/chapter-{N}`, CDN ảnh `cc3t.net`, selector khác toàn bộ. Đã probe
/// thật 2026-08-26:
///
/// - Listing: trang chủ **không phân trang** (cứng ~20, `?page=N` trả trùng
///   100% — verify pages 1..4 identical). `/truyen-moi-cap-nhat` và `/search?q=`
///   đều **500**. Đường duyệt sâu sống: `/truyen-hot`, `/the-loai/{genre}` —
///   nhưng cùng không phân trang thật. ⇒ `fetchManga` trả danh sách `/truyen-hot`
///   và **bỏ qua tham số page** (site không có phân trang).
/// - Chi tiết `/{slug}` → `h1[itemprop=name]`, bìa `img[itemprop=image]`, mô tả
///   `[itemprop=description] p`, chương `div.item-name a.chapter-name`.
/// - Trang đọc `/{slug}/chapter-{N}` → ảnh `img.lazy[data-src]` (src là
///   placeholder), CDN `cc3t.net` **bắt buộc Referer**.
class TruyenQQVnBackend extends SourceBackend {
  TruyenQQVnBackend({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String origin = 'https://truyenqq.com.vn';

  /// CDN `cc3t.net` chặn hotlink — thiếu Referer là 403 text/html.
  @override
  String get referer => '$origin/';

  static const String _ua =
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/125.0 Safari/537.36';

  Future<dom.Document> _html(String path) async {
    final res = await _client
        .get(
          Uri.parse('$origin$path'),
          headers: {
            'User-Agent': _ua,
            'Accept': 'text/html,application/xhtml+xml',
            'Referer': referer,
          },
        )
        .timeout(const Duration(seconds: 20));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        'Máy chủ trả về lỗi ${res.statusCode}.',
        statusCode: res.statusCode,
      );
    }
    return parser.parse(utf8.decode(res.bodyBytes, allowMalformed: true));
  }

  // ------------------------------------------------------------------ Truyện

  /// Site **không phân trang** dù ở trang nào (trả trùng page 1) — trả danh sách
  /// `/truyen-hot` và bỏ qua [page]. Hardcode một genre sẽ thiên vị — dùng
  /// "truyện hot" làm mặt định. (See class doc.)
  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    final doc = await _html('/truyen-hot');
    return doc.querySelectorAll('div.item').map(_mangaFromItem).toList();
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    final kw = Uri.encodeQueryComponent(keyword);
    final doc = await _html('/tim-kiem?s=$kw');
    return doc.querySelectorAll('div.item').map(_mangaFromItem).toList();
  }

  @override
  Future<Manga> fetchMangaDetail(String id) async {
    final doc = await _html('/$id');
    return Manga(
      id: id,
      title: doc.querySelector('h1[itemprop="name"]')?.text.trim() ?? id,
      coverUrl: _src(doc.querySelector('img[itemprop="image"]')),
      description: _detailDescription(doc),
    );
  }

  String _detailDescription(dom.Document doc) {
    final el = doc.querySelector('[itemprop="description"]');
    return el?.text.trim() ?? '';
  }

  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);

  // ---------------------------------------------------------------- Chương

  @override
  Future<List<Chapter>> fetchChapters(String id) async {
    final doc = await _html('/$id');
    final scraped = doc.querySelectorAll('div.item-name a.chapter-name').map((
      a,
    ) {
      final href = a.attributes['href'] ?? '';
      final chapId = href.replaceAll(RegExp(r'^/'), '');
      return Chapter(
        id: chapId,
        title: a.text.trim(),
        number: _chapterNumber(chapId),
      );
    }).toList();
    // Trang liệt kê chương mới-trước (chapter-11 trước chapter-1) — cũ → mới.
    return oldestFirst(scraped);
  }

  @override
  Future<List<String>> fetchChapterPages(String chapterId) async {
    final doc = await _html('/$chapterId');
    return doc
        .querySelectorAll('div.reading-content img.lazy')
        .map((img) => _src(img))
        .where((u) => u != null && u.isNotEmpty)
        .cast<String>()
        .toList();
  }

  // ----------------------------------------------------------------- Mapper

  /// `div.item` dùng chung cho `/truyen-hot`, `/the-loai/{genre}`, `/tim-kiem`.
  /// Cấu trúc đôi chút khác nhau (hot/genre: `<a>` bọc `img + div.caption h3`;
  /// search: `div.cover a` + `div.info h3`) — quy về: href = `a[href]` trỏ slug,
  /// title từ `h3`, ảnh từ `img` đầu tiên, chapter mới từ `div.caption p`.
  Manga _mangaFromItem(dom.Element item) {
    final img = item.querySelector('img');
    final h3 = item.querySelector('h3 a, h3');
    final href = _mangaHref(item);
    return Manga(
      id: href,
      title: h3?.text.trim() ?? '',
      coverUrl: img == null ? null : _resolve(img.attributes['src'] ?? ''),
      latestChapter: _latestChapter(item),
    );
  }

  static String _latestChapter(dom.Element item) {
    final p = item.querySelector('div.caption p');
    return p?.text.trim() ?? '';
  }

  /// `a[href]` trỏ đúng slug truyện `/{slug}` (lọc bỏ link nav/thẻ loại) — trả
  /// slug không dấu `/` đầu, dùng làm id.
  static String _mangaHref(dom.Element item) {
    for (final a in item.querySelectorAll('a[href]')) {
      final h = a.attributes['href'] ?? '';
      if (RegExp(r'^/[a-z0-9-]+$').hasMatch(h)) {
        return h.replaceAll(RegExp(r'^/'), '');
      }
    }
    return '';
  }

  /// `{slug}/chapter-{N}` → số chương (giữ String).
  static String? _chapterNumber(String chapterId) {
    final m = RegExp(r'chapter-([0-9.]+)$').firstMatch(chapterId);
    return m?.group(1);
  }

  static String _resolve(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return '';
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    return origin + (s.startsWith('/') ? s : '/$s');
  }

  static String? _src(dom.Element? el) {
    if (el == null) return null;
    // Ảnh đọc lấy `data-src` — `src` là placeholder (placeholder.jpg/loading.svg).
    final ds = el.attributes['data-src']?.trim() ?? '';
    if (ds.isNotEmpty) return _resolve(ds);
    final s = el.attributes['src']?.trim() ?? '';
    return s.isEmpty ? null : _resolve(s);
  }
}

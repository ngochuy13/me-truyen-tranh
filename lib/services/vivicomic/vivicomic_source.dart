import 'dart:convert';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;
import 'package:http/http.dart' as http;

import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../source/chapter_order.dart';
import '../source/source_backend.dart';

/// Nguồn ViviComic — HTML tĩnh thuần, **không cần Referer** cho ảnh (dễ nhất
/// trong nhóm N3). Đã probe thật 2026-08-26:
/// - Listing `/danh-sach-truyen?page={n}`, mỗi trang 40 item `div.comic-card`.
/// - Chi tiết `/{slug}`, chương nằm `#chapterList a.chapter-item`.
///
/// Bẫy 1: href chương **không** nằm dưới `/truyen-tranh/` mà là `/{slug}-chap-{n}`.
/// Bẫy 2: id chương **có thập phân** (`chap-1.2`) — phải giữ **String** nguyên
/// vẹn (không parse float), vì nó dùng làm path ảnh `img2/{slug}/1.2/page_N.jpg`.
class ViviComicBackend extends SourceBackend {
  ViviComicBackend({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String siteBase = 'https://vivicomic.com';

  /// CDN ảnh vivicomic không chặn hotlink — không gửi header thừa.
  @override
  String? get referer => null;

  static const String _ua =
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/125.0 Safari/537.36';

  Future<dom.Document> _html(String path) async {
    final res = await _client
        .get(Uri.parse('$siteBase$path'), headers: {'User-Agent': _ua})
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

  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    final p = page < 1 ? 1 : page;
    final doc = await _html('/danh-sach-truyen${p > 1 ? '?page=$p' : ''}');
    return doc.querySelectorAll('div.comic-card').map(_mangaFromCard).toList();
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    final p = page < 1 ? 1 : page;
    final kw = Uri.encodeQueryComponent(keyword);
    final doc = await _html('/tim-kiem?q=$kw${p > 1 ? '&page=$p' : ''}');
    return doc.querySelectorAll('div.comic-card').map(_mangaFromCard).toList();
  }

  @override
  Future<Manga> fetchMangaDetail(String id) async {
    final doc = await _html('/truyen-tranh/$id');
    return Manga(
      id: id,
      title: doc.querySelector('h1.comic-title')?.text.trim() ?? id,
      coverUrl: _src(doc.querySelector('img.comic-cover-img')),
      description: _detailDescription(doc),
    );
  }

  /// Trang chi tiết **không có khối mô tả** (rỗng trên cả 2 truyện probe) —
  /// trả chuỗi rỗng, không đoán.
  String _detailDescription(dom.Document doc) {
    final el = doc.querySelector('[itemprop="description"]');
    if (el == null) return '';
    final t = el.text.trim();
    return t == 'Đọc truyện' || t.isEmpty ? '' : t;
  }

  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);

  // ---------------------------------------------------------------- Chương

  @override
  Future<List<Chapter>> fetchChapters(String id) async {
    final doc = await _html('/truyen-tranh/$id');
    final scraped = doc.querySelectorAll('#chapterList a.chapter-item').map((
      a,
    ) {
      final href = a.attributes['href'] ?? '';
      return Chapter(
        id: _chapterId(href),
        title: a.querySelector('span.chap-name')?.text.trim() ?? '',
        number: _chapterNumber(_chapterId(href)),
      );
    }).toList();
    // Trang liệt kê chương mới-trước (chap-12 trước chap-1) — đảo về cũ → mới.
    return oldestFirst(scraped);
  }

  @override
  Future<List<String>> fetchChapterPages(String chapterId) async {
    final doc = await _html('/$chapterId');
    return doc
        .querySelectorAll('div.reader-content img.reader-img')
        .map(_src)
        .where((u) => u != null && u.isNotEmpty)
        .cast<String>()
        .toList();
  }

  // ----------------------------------------------------------------- Mapper

  Manga _mangaFromCard(dom.Element card) {
    final link = card.querySelector('.comic-card-title a, a.comic-card-thumb');
    final href = link?.attributes['href'] ?? '';
    return Manga(
      id: _cleanSlug(href),
      title: card.querySelector('.comic-card-title a')?.text.trim() ?? '',
      coverUrl: _src(card.querySelector('img.comic-thumb-img')),
      latestChapter: card.querySelector('.chap-link')?.text.trim(),
    );
  }

  /// Từ `https://vivicomic.com/truyen-tranh/{slug}` → `{slug}`.
  static String _cleanSlug(String raw) {
    final s = raw.trim().replaceAll(RegExp(r'^/'), '');
    final segs = s.split('/');
    return segs.isEmpty ? s : segs.last.split('?').first;
  }

  /// Từ `https://vivicomic.com/{slug}-chap-{n}` → `{slug}-chap-{n}`
  /// (path sau host, dùng làm chapterId để fetch trang đọc).
  static String _chapterId(String href) {
    final s = href.trim();
    final baseIdx = s.indexOf(siteBase);
    final path = baseIdx >= 0 ? s.substring(baseIdx + siteBase.length) : s;
    return path.replaceAll(RegExp(r'^/'), '');
  }

  /// Số chương giữ **String** nguyên vẹn gồm cả phần thập phân: `chap-1.2` → `1.2`
  /// (không parse float — sẽ nuốt mất `.2` của `1.10` hay làm tròn sai).
  static String? _chapterNumber(String chapterId) {
    final m = RegExp(r'-chap-([0-9.]+)$').firstMatch(chapterId);
    return m?.group(1);
  }

  static String? _src(dom.Element? el) {
    if (el == null) return null;
    final s = el.attributes['src']?.trim() ?? '';
    if (s.isNotEmpty) return s;
    final ds = el.attributes['data-src']?.trim() ?? '';
    return ds.isEmpty ? null : ds;
  }
}

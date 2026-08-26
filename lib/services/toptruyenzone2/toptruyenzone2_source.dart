import 'dart:convert';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;
import 'package:http/http.dart' as http;

import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../source/chapter_order.dart';
import '../source/source_backend.dart';

/// Nguồn TopTruyenZone2 (`www.toptruyenzone10.com`) — HTML tĩnh, **bắt buộc
/// Referer** để tải ảnh (CDN `sNN.anhvip.xyz` chặn hotlink). Đã probe thật
/// 2026-08-26:
/// - Listing `/tim-truyen?page={n}`, mỗi trang 36 item `div.item-manga`.
/// - Chi tiết `/truyen-tranh/{slug}/{comicId}`, chương `#list-chapter-dt li.row
///   a.chapter` mang `data-chapter` (số) + `data-id` (chapterId dựng URL).
/// - Trang đọc `/truyen-tranh/{slug}/chapter-{n}/{dataId}`, ảnh
///   `div.list-image-detail div.page-chapter img` — URL **protocol-relative**
///   `//sNN.anhvip.xyz/...` → phải prefix `https:`.
class TopTruyenZone2Backend extends SourceBackend {
  TopTruyenZone2Backend({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  static const String origin = 'https://www.toptruyenzone10.com';

  /// CDN bắt buộc Referer — thiếu là 403 text/html, ảnh trắng mà không log.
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

  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    final p = page < 1 ? 1 : page;
    final doc = await _html('/tim-truyen${p > 1 ? '?page=$p' : ''}');
    return doc.querySelectorAll('div.item-manga').map(_mangaFromItem).toList();
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    final p = page < 1 ? 1 : page;
    final kw = Uri.encodeQueryComponent(keyword);
    final doc = await _html(
      '/tim-truyen?keyword=$kw${p > 1 ? '&page=$p' : ''}',
    );
    return doc.querySelectorAll('div.item-manga').map(_mangaFromItem).toList();
  }

  /// Id truyện = `{slug}/{comicId}` (path sau `/truyen-tranh/`) — đủ để dựng
  /// lại trang chi tiết lẫn so slug gốc khi lọc chương cam nữa.
  @override
  Future<Manga> fetchMangaDetail(String id) async {
    final doc = await _html('/truyen-tranh/$id');
    return Manga(
      id: id,
      title: doc.querySelector('h1.title-manga')?.text.trim() ?? id,
      coverUrl: _src(doc.querySelector('img.image-comic')),
      description: _detailDescription(doc),
    );
  }

  String _detailDescription(dom.Document doc) {
    final el = doc.querySelector('.detail-summary, [itemprop="description"]');
    return el?.text.trim() ?? '';
  }

  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);

  // ---------------------------------------------------------------- Chương

  @override
  Future<List<Chapter>> fetchChapters(String id) async {
    final doc = await _html('/truyen-tranh/$id');
    final slug = _slugOf(id);
    final scraped = doc
        .querySelectorAll('#list-chapter-dt li.row a.chapter')
        .where((a) {
          final href = a.attributes['href'] ?? '';
          // Site nhồi 1 dòng spam `li.row[style="display:none"]` trỏ sang truyện
          // khác (data-id lạ, đặt đầu danh sách) — lọc bằng slug truyện hiện tại.
          return href.contains('/$slug/');
        })
        .map((a) {
          final href = a.attributes['href'] ?? '';
          final dataId = a.attributes['data-id'] ?? '';
          final num = a.attributes['data-chapter'] ?? '';
          return Chapter(
            id: _chapterId(slug, num, dataId, href),
            title: a.text.trim(),
            number: num.isEmpty ? null : num,
          );
        })
        .toList();
    // Trang liệt kê chương mới-trước (117 → 1) — đảo về cũ → mới.
    return oldestFirst(scraped);
  }

  /// Dựng chapterId bằng `data-id` + `data-chapter` theo cấu trúc site. Rơi về
  /// path rút từ href nếu thiếu data-id (phòng thủ, hiếm gặp).
  static String _chapterId(
    String slug,
    String num,
    String dataId,
    String href,
  ) {
    if (dataId.isNotEmpty && num.isNotEmpty) {
      return '$slug/chapter-$num/$dataId';
    }
    return _pathAfterTruyenTranh(href);
  }

  /// `/truyen-tranh/{slug}/chapter-{n}/{dataId}` → `{slug}/chapter-{n}/{dataId}`.
  static String _pathAfterTruyenTranh(String href) {
    final s = href.trim().replaceAll(RegExp(r'^https?://[^/]+'), '');
    return s
        .replaceAll(RegExp(r'^/truyen-tranh/'), '')
        .replaceAll(RegExp(r'^/'), '');
  }

  @override
  Future<List<String>> fetchChapterPages(String chapterId) async {
    final doc = await _html('/truyen-tranh/$chapterId');
    return doc
        .querySelectorAll('div.list-image-detail div.page-chapter img')
        .map((img) => _resolveImage(img.attributes['src'] ?? ''))
        .where((u) => u.isNotEmpty)
        .toList();
  }

  /// URL ảnh là **protocol-relative** `//s12.anhvip.xyz/...` — phải prefix
  /// `https:`, kẻo trình đọc dò theo scheme của trang đang hiển thị (ra http:).
  static String _resolveImage(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return '';
    if (s.startsWith('https:') || s.startsWith('http:')) return s;
    if (s.startsWith('//')) return 'https:$s';
    return s.startsWith('/')
        ? '${origin.substring(0, origin.indexOf(':'))}:$s'
        : s;
  }

  // ----------------------------------------------------------------- Mapper

  Manga _mangaFromItem(dom.Element item) {
    final titleA = item.querySelector('a.title-manga');
    final href = titleA?.attributes['href'] ?? '';
    final slug = _slugFromHref(href);
    final comicId = titleA?.attributes['data-id'] ?? '';
    return Manga(
      id: slug.isEmpty ? pathId(href) : '$slug/$comicId',
      title: titleA?.text.trim() ?? '',
      coverUrl: _src(item.querySelector('img.image-item')),
      latestChapter: item
          .querySelector('.caption li.chapter-detail a.chapter')
          ?.text
          .trim(),
    );
  }

  /// Id từ raw href (khi thiếu data-id) — giữ path sau `/truyen-tranh/`.
  static String pathId(String href) {
    final s = href.replaceAll(RegExp(r'^https?://[^/]+'), '');
    return s
        .replaceAll(RegExp(r'^/truyen-tranh/'), '')
        .replaceAll(RegExp(r'^/'), '');
  }

  static String _slugFromHref(String href) {
    final s = href.trim().replaceAll(
      RegExp(r'^https?://[^/]+/truyen-tranh/'),
      '',
    );
    return s.split('/').first.split('?').first;
  }

  /// `/truyen-tranh/{slug}/{comicId}` → `{slug}` (phần đầu của id).
  static String _slugOf(String id) {
    final segs = id.split('/');
    return segs.isEmpty ? id : segs.first;
  }

  static String? _src(dom.Element? el) {
    if (el == null) return null;
    final s = el.attributes['src']?.trim() ?? '';
    if (s.isNotEmpty) return _resolveImage(s);
    final ds = el.attributes['data-src']?.trim() ?? '';
    return ds.isEmpty ? null : _resolveImage(ds);
  }
}

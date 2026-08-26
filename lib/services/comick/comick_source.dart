import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../source/chapter_order.dart';
import '../source/source_backend.dart';

/// Nguồn ComicK — API JSON, có bản dịch tiếng Việt + 18 ngôn ngữ.
///
/// Đã probe thật (2026-08-26):
/// - List feed mới cập nhật: `GET /api/chapters/latest?lang=vi&page=N` →
///   `{data:[comic...]}` (id dùng **slug**, bìa `default_thumbnail`,
///   chương mới nhất trong `chapter_latest_by_langs`).
/// - `/api/v1/search` và `/api/search` bị Cloudflare chặn (403) hoặc không
///   tồn tại — search **tạm bỏ**, trả rỗng có TODO(BE).
/// - Chương: `GET /api/comics/{slug}/chapter-list?lang=vi&page=1` → mới-trước.
/// - Trang: `GET /api/comics/{slug}/{hid}-chapter-{chap}-{lang}` → JSON
///   `chapter.images[]` (mỗi phần tử có `url` tuyệt đối).
/// - Ảnh bắt buộc `Referer: https://comick.live/` (thiếu → 403 Cloudflare) và
///   có rate-limit 429 thật.
class ComickBackend extends SourceBackend {
  ComickBackend({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String apiBase = 'https://comick.live';

  /// Ảnh của comick chặn hotlink — bắt buộc Referer đúng origin.
  @override
  String? get referer => 'https://comick.live/';

  Map<String, String> _headers() => const {
    'Accept': 'application/json',
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
        'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36',
  };

  Future<Map<String, dynamic>> _getJson(
    String path, {
    List<(String, String)>? query,
  }) async {
    final qs = query == null || query.isEmpty
        ? ''
        : '?${query.map((e) => '${Uri.encodeQueryComponent(e.$1)}'
              '=${Uri.encodeQueryComponent(e.$2)}').join('&')}';
    final res = await _client.get(
      Uri.parse('$apiBase$path$qs'),
      headers: _headers(),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        'Máy chủ trả về lỗi ${res.statusCode}.',
        statusCode: res.statusCode,
      );
    }
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  // ------------------------------------------------------------------ Truyện

  /// Feed "mới cập nhật" — endpoint JSON sống duy nhất đã xác minh.
  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    final q = <(String, String)>[('lang', 'vi'), ('page', '$page')];
    final body = await _getJson('/api/chapters/latest', query: q);
    return _toMangaList(body['data']);
  }

  /// Search bị Cloudflare chặn (403) — chưa có path discovery, trả rỗng thay
  /// vì giả làm chạy được.
  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    // TODO(BE): comick search bị Cloudflare chặn — chưa có path discovery
    return const [];
  }

  @override
  Future<Manga> fetchMangaDetail(String id) async {
    // Chi tiết đầy đủ nằm ở `chapter.comic` của mỗi chương — lấy chương đầu
    // (mới nhất) rồi map ngược lại. Không có endpoint JSON comic đơn lẻ.
    final body = await _getJson(
      '/api/comics/$id/chapter-list',
      query: [('lang', 'vi'), ('page', '1')],
    );
    final list = (body['data'] as List?) ?? const [];
    if (list.isEmpty) {
      throw ApiException(
        'Không tìm thấy chương nào cho truyện.',
        statusCode: 200,
      );
    }
    final chapter = list.first as Map<String, dynamic>;
    final hid = chapter['hid']?.toString() ?? '';
    final chap = chapter['chap']?.toString() ?? '';
    final lang = chapter['lang']?.toString() ?? 'vi';
    final pages = await _getJson('/api/comics/$id/$hid-chapter-$chap-$lang');
    final comic = (pages['chapter'] as Map?)?['comic'];
    if (comic is! Map) {
      throw ApiException('Không đọc được chi tiết truyện.', statusCode: 200);
    }
    return _mapManga(comic as Map<String, dynamic>, slug: id);
  }

  /// Không có endpoint thống kê — trả 0 để UI không gãy.
  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);

  // ---------------------------------------------------------------- Chương

  @override
  Future<List<Chapter>> fetchChapters(String mangaId) async {
    final q = <(String, String)>[('lang', 'vi'), ('page', '1')];
    final body = await _getJson('/api/comics/$mangaId/chapter-list', query: q);
    final list = (body['data'] as List?) ?? const [];
    final chapters = list
        .map((e) => _mapChapter(e as Map<String, dynamic>, mangaId))
        .toList();
    // API trả mới-trước (id giảm dần) — chuẩn hoá về cũ → mới.
    return oldestFirst(chapters);
  }

  @override
  Future<List<String>> fetchChapterPages(String chapterId) async {
    // chapterId là đường dẫn `/api/comics/{slug}/{hid}-chapter-{chap}-{lang}`
    // (không chứa apiBase) — gắn base rồi đọc `chapter.images[]`.
    //
    // TODO(BE): comick rate-limit 429 — cần throttle ở downloader
    final body = await _getJson(chapterId);
    final images = (body['chapter'] as Map?)?['images'];
    final list = images is List ? images : const [];
    final pages = list
        .map((e) => (e is Map ? e['url'] : e)?.toString() ?? '')
        .where((u) => u.isNotEmpty)
        .toList();
    if (pages.isEmpty) {
      throw ApiException(
        'Không đọc được danh sách ảnh của chương.',
        statusCode: 200,
      );
    }
    return pages;
  }

  // ----------------------------------------------------------------- Mapper

  List<Manga> _toMangaList(Object? data) {
    final list = data as List? ?? const [];
    return list.map((e) => _mapManga(e as Map<String, dynamic>)).toList();
  }

  /// Item comick: `id` là số, nhưng id tương tác với API là **slug** (đường
  /// dẫn). Bìa để ở `default_thumbnail` (feed)/`cover` (detail).
  Manga _mapManga(Map<String, dynamic> raw, {String? slug}) {
    final id = slug ?? raw['slug']?.toString() ?? raw['id']?.toString() ?? '';
    return Manga(
      id: id,
      title: raw['title']?.toString().trim() ?? '',
      description: _stripHtml((raw['description'] ?? '').toString()),
      authors: _splitAuthors(raw['author_names']?.toString() ?? ''),
      genres: <String>[],
      status: raw['status']?.toString() ?? '',
      coverUrl: (raw['default_thumbnail'] ?? raw['cover'])?.toString(),
      latestChapter: _latestChapterNumber(raw),
      rating: _rating(raw),
    );
  }

  Chapter _mapChapter(Map<String, dynamic> raw, String slug) {
    return Chapter(
      id:
          '/api/comics/$slug/${raw['hid']}-chapter-'
          '${raw['chap']}-${raw['lang'] ?? 'vi'}',
      number: raw['chap']?.toString(),
      title: raw['title']?.toString() ?? '',
      translatedLanguage: raw['lang']?.toString() ?? 'vi',
      publishAt: DateTime.tryParse(raw['publish_at']?.toString() ?? ''),
    );
  }

  /// Lấy số chương mới nhất theo ngôn ngữ đang xem từ `chapter_latest_by_langs`.
  String? _latestChapterNumber(Map<String, dynamic> raw) {
    final langs = raw['chapter_latest_by_langs'];
    if (langs is! Map) return null;
    final node = langs['vi'] ?? langs['en'];
    if (node is! Map) return null;
    return node['chapter_number']?.toString();
  }

  /// `rating` là float 1–10 (ComicK) — để nguyên, UI tự chuẩn hoá nếu cần.
  double _rating(Map<String, dynamic> raw) {
    for (final key in const ['rating', 'bayesian_rating']) {
      final v = raw[key];
      if (v is num) return v.toDouble();
    }
    return 0;
  }

  /// Bỏ thẻ HTML lẫn trong `description` (ComicK nhúng `<p>`).
  String _stripHtml(String s) {
    if (s.isEmpty) return '';
    return s
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .trim();
  }

  List<String> _splitAuthors(String raw) {
    if (raw.isEmpty) return const [];
    return raw
        .split(',')
        .map((a) => a.trim())
        .where((a) => a.isNotEmpty)
        .toList();
  }
}

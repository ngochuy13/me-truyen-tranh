import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../source/chapter_order.dart';
import '../source/source_backend.dart';

/// Nguồn MangaBall — JSON API bắt buộc cookie + CSRF. Trang chủ render JS
/// (HTML tĩnh rỗng) nên phải đi đường API. Không cần Referer cho ảnh.
class MangaballBackend extends SourceBackend {
  MangaballBackend({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String siteBase = 'https://mangaball.net';

  /// Ảnh của mangaball (bulbasaur CDN) không chặn hotlink.
  @override
  String? get referer => null;

  /// Token CSRF đã bootstrap — mọi lời gọi POST buộc mang theo;
  /// thiếu là API trả 403.
  String? _csrfToken;
  bool _bootstrapped = false;

  Map<String, String> _jsonHeaders({bool csrf = false}) => {
    'Accept': 'application/json',
    'User-Agent': 'me-truyen-tranh/0.1 (dev; hackathon)',
    if (csrf && _csrfToken != null) 'X-CSRFToken': _csrfToken!,
  };

  /// Bootstrap: `GET /` để nhận cookie (http.Client giữ cookie jar) + đọc
  /// `meta[name=csrf-token]`. Phải chạy trước mọi POST, kẻo 403.
  Future<void> _ensureBootstrap() async {
    if (_bootstrapped) return;
    _bootstrapped = true;
    final res = await _client.get(Uri.parse('$siteBase/'));
    final body = utf8.decode(res.bodyBytes);
    final match = RegExp(
      r'''<meta[^>]*name=["']csrf-token["'][^>]*content=["']([^"']+)["']''',
      caseSensitive: false,
    ).firstMatch(body);
    _csrfToken = match?.group(1);
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    String body, {
    bool csrf = true,
  }) async {
    if (csrf) await _ensureBootstrap();
    final res = await _client.post(
      Uri.parse('$siteBase$path'),
      headers: _jsonHeaders(csrf: csrf),
      body: body,
    );
    if (res.statusCode == 403) {
      throw ApiException(
        'Máy chủ từ chối (403) — thiếu/sai CSRF token hay cookie.',
        statusCode: 403,
      );
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        'Máy chủ trả về lỗi ${res.statusCode}.',
        statusCode: res.statusCode,
      );
    }
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  // ------------------------------------------------------------------ Truyện

  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    final body = await _postJson(
      '/api/v1/title/search/',
      'search_type=getRecentlyUpdatedChapter&page=$page',
    );
    return _toMangaList(body['data']);
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    final body = await _postJson(
      '/api/v1/title/search/',
      'search_type=search&keyword=${Uri.encodeQueryComponent(keyword)}'
          '&page=$page',
    );
    return _toMangaList(body['data']);
  }

  @override
  Future<Manga> fetchMangaDetail(String id) async {
    final body = await _postJson(
      '/api/v1/title/search/',
      'search_type=title&title_id=$id',
    );
    final data = body['data'];
    final list = data is List && data.isNotEmpty ? data : const [{}];
    return _mapManga(list.first as Map<String, dynamic>, id);
  }

  /// Không có endpoint thống kê riêng — trả 0.
  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);

  // ---------------------------------------------------------------- Chương

  @override
  Future<List<Chapter>> fetchChapters(String titleId) async {
    final body = await _postJson(
      '/api/v1/chapter/chapter-listing-by-title-id/',
      'title_id=$titleId',
    );
    final translations = body['data'] ?? body['translations'] ?? const [];
    final chapters = <Chapter>[];
    for (final t in translations is List ? translations : const []) {
      final map = t as Map<String, dynamic>;
      // Bắt buộc lọc tiếng Việt — nguồn đa ngôn ngữ.
      final lang = (map['language']?.toString() ?? '').toLowerCase();
      if (!_isVi(lang)) continue;
      chapters.add(_mapChapter(map));
    }
    // Ủng hộ mới-trước cho mọi metadata ngôn ngữ đã lọc.
    return oldestFirst(chapters);
  }

  @override
  Future<List<String>> fetchChapterPages(String translationId) async {
    final res = await _client.get(
      Uri.parse('$siteBase/chapter-detail/$translationId/'),
      headers: _jsonHeaders(),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        'Máy chủ trả về lỗi ${res.statusCode}.',
        statusCode: res.statusCode,
      );
    }
    final html = utf8.decode(res.bodyBytes);
    final pages = _parseChapterImages(html);
    if (pages.isEmpty) {
      throw ApiException(
        'Không đọc được biến chapterImages trên trang chương.',
        statusCode: 200,
      );
    }
    return pages;
  }

  /// Trang chương nhúng danh sách ảnh trong biến JS `chapterImages`.
  /// Tách phần trước `;` rồi decode JSON — cố ý không regex bắtng URL trong
  /// mảng vì CDN thay nền dễ đổi dạng.
  List<String> _parseChapterImages(String html) {
    final start = html.indexOf('chapterImages');
    if (start < 0) return const [];
    // Tìm dấu `= [ ... ]` — mảng URL đóng tại dấu `;` đầu tiên.
    final eq = html.indexOf('=', start);
    if (eq < 0) return const [];
    final body = html.substring(eq + 1);
    final end = body.indexOf(';');
    final chunk = (end >= 0 ? body.substring(0, end) : body).trim();
    if (chunk.isEmpty || !chunk.startsWith('[')) return const [];
    try {
      final list = jsonDecode(chunk) as List;
      return list
          .map((e) {
            final u = (e is Map ? (e['url'] ?? e['src']) : e)?.toString() ?? '';
            return _resolveImageUrl(u);
          })
          .where((u) => u.isNotEmpty)
          .toList();
    } on FormatException {
      return const [];
    }
  }

  /// Ảnh mangaball trả đường tương đối — nối vào site. Bỏ icon nhóm.
  String _resolveImageUrl(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return '';
    final lower = s.split('?').first.toLowerCase();
    if (lower.contains('/storage/groups/icons/') ||
        lower.contains('/groups/icons/')) {
      return '';
    }
    if (s.startsWith('http')) return s.replaceFirst(RegExp('^http:'), 'https:');
    if (s.startsWith('//')) return 'https:$s';
    if (s.startsWith('/')) return '$siteBase$s';
    return s;
  }

  bool _isVi(String lang) {
    final l = lang.toLowerCase();
    return l == 'vi' || l.contains('viet');
  }

  // ----------------------------------------------------------------- Mapper

  List<Manga> _toMangaList(Object? data) {
    final list = data as List? ?? const [];
    return list.map((e) => _mapManga(e as Map<String, dynamic>)).toList();
  }

  /// Item truyện mangaball: `id` 24-hex, `title`, `thumbnailUrl`/`coverUrl`.
  /// Đọc nhiều tên field phòng API đổi.
  Manga _mapManga(Map<String, dynamic> raw, [String? fallbackId]) {
    final id = raw['id']?.toString() ?? fallbackId ?? '';
    final title = (raw['title'] ?? raw['name'] ?? '').toString().trim();
    final cover = (raw['thumbnailUrl'] ?? raw['coverUrl'] ?? raw['cover'] ?? '')
        ?.toString();
    return Manga(
      id: id,
      title: title,
      description: (raw['description'] ?? '').toString(),
      coverUrl: cover == null || cover.isEmpty ? null : _resolveImageUrl(cover),
      status: (raw['status'] ?? '').toString(),
      latestChapter: raw['latestChapter']?.toString(),
    );
  }

  Chapter _mapChapter(Map<String, dynamic> raw) {
    return Chapter(
      id: raw['id']?.toString() ?? '',
      number: raw['chapter']?.toString(),
      title: raw['title'] ?? raw['name']?.toString() ?? '',
      translatedLanguage: raw['language']?.toString() ?? 'vi',
      publishAt: DateTime.tryParse(raw['createdAt']?.toString() ?? ''),
    );
  }
}

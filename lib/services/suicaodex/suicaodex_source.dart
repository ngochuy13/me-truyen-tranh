import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../source/chapter_order.dart';
import '../source/source_backend.dart';

/// Nguồn SuicaoDex — API JSON kiểu WeebDex, tương thích schema MangaDex.
/// Sạch nhất trong nhóm API: không cần Referer, không cookie, không CSRF.
class SuicaodexBackend extends SourceBackend {
  SuicaodexBackend({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// API nằm ở `wd.suicaodex.com`, không phải `api.suicaodex.com`.
  static const String apiBase = 'https://wd.suicaodex.com';
  static const String coverBase = 'https://i.suicaodex.com/covers';
  static const int pageSize = 20;

  /// Ảnh của suicaodex không chặn hotlink — không cần Referer.
  @override
  String? get referer => null;

  Map<String, String> _headers() => const {
    'Accept': 'application/json',
    'User-Agent': 'me-truyen-tranh/0.1 (dev; hackathon)',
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

  @override
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    final q = <(String, String)>[('limit', '$pageSize'), ('page', '$page')];
    final body = await _getJson('/manga', query: q);
    return _toMangaList(body['data']);
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    final q = <(String, String)>[
      // Param tìm kiếm thật là `title`, không phải `keyword`/`q`.
      ('title', keyword),
      ('limit', '$pageSize'),
      ('page', '$page'),
    ];
    final body = await _getJson('/manga', query: q);
    return _toMangaList(body['data']);
  }

  @override
  Future<Manga> fetchMangaDetail(String id) async {
    final body = await _getJson('/manga/$id');
    return _mapManga(body['data']);
  }

  /// Không có endpoint thống kê — trả 0 để UI không gãy.
  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);

  // ---------------------------------------------------------------- Chương

  @override
  Future<List<Chapter>> fetchChapters(String mangaId) async {
    final q = <(String, String)>[('tlang', 'vi'), ('order', 'desc')];
    final body = await _getJson('/manga/$mangaId/chapters', query: q);
    final list = (body['data'] as List?) ?? const [];
    final chapters = list
        .map((e) => _mapChapter(e as Map<String, dynamic>))
        .toList();
    // API trả order=desc (mới trước) — chuẩn hoá về cũ → mới.
    return oldestFirst(chapters);
  }

  @override
  Future<List<String>> fetchChapterPages(String chapterId) async {
    final body = await _getJson('/chapter/$chapterId');
    final node = (body['node'] as String?)?.replaceAll(RegExp(r'/+$'), '');
    final cid = (body['id'] ?? chapterId).toString();
    var pages = body['data'];
    if (pages is! List || pages.isEmpty) pages = body['data_optimized'];
    if (pages is! List || pages.isEmpty) {
      throw ApiException(
        'Không đọc được danh sách ảnh của chương.',
        statusCode: 200,
      );
    }
    if (node == null || node.isEmpty) {
      throw ApiException(
        'Thiếu node CDN trong phản hồi chapter.',
        statusCode: 200,
      );
    }
    return pages.map((p) {
      final name = (p is Map ? p['name'] : p)?.toString() ?? '';
      return '$node/data/$cid/$name';
    }).toList();
  }

  // ----------------------------------------------------------------- Mapper

  /// Mapper dùng chung cho list lẫn detail: item kiểu WeebDex có `id` ngang
  /// hàng với `title`, không bọc trong `attributes` như MangaDex.
  List<Manga> _toMangaList(Object? data) {
    final list = data as List? ?? const [];
    return list.map((e) => _mapManga(e as Map<String, dynamic>)).toList();
  }

  Manga _mapManga(Map<String, dynamic> raw) {
    final id = raw['id']?.toString() ?? '';
    final rel = (raw['relationships'] as Map?) ?? const {};

    final title =
        (raw['title'] as String?)?.trim() ??
        _firstAltTitle(raw['alt_titles']) ??
        '';
    final description =
        (raw['description'] as String?)?.replaceAll('\n___\n', '\n\n').trim() ??
        '';

    final authors = <String>[];
    final authorList = rel['authors'];
    if (authorList is List) {
      for (final a in authorList) {
        final n = (a is Map ? a['name'] : null)?.toString().trim();
        if (n != null && n.isNotEmpty) authors.add(n);
      }
    }

    final genres = <String>[];

    String? coverUrl;
    final cover = rel['cover'];
    if (cover is Map) {
      final cid = cover['id']?.toString();
      if (cid != null && cid.isNotEmpty) {
        final ext = (cover['ext']?.toString() ?? '.jpg');
        final safeExt = ext.startsWith('.') ? ext : '.$ext';
        coverUrl = '$coverBase/$id/$cid$safeExt';
      }
    }

    return Manga(
      id: id,
      title: title,
      description: description,
      authors: authors,
      genres: genres,
      status: raw['status']?.toString() ?? '',
      coverUrl: coverUrl,
      latestChapter: raw['latestChapter']?.toString(),
    );
  }

  Chapter _mapChapter(Map<String, dynamic> raw) {
    return Chapter(
      id: raw['id']?.toString() ?? '',
      number: raw['chapter']?.toString(),
      title: raw['title']?.toString() ?? '',
      translatedLanguage: raw['language']?.toString() ?? 'vi',
      publishAt: DateTime.tryParse(raw['publishAt']?.toString() ?? ''),
    );
  }

  /// `alt_titles` dạng {vi: [...], en: [...]} — ưu tiên tiếng Việt.
  String? _firstAltTitle(Object? alt) {
    if (alt is! Map) return null;
    for (final lang in const ['vi', 'en']) {
      final v = alt[lang];
      final s = (v is List ? (v.isEmpty ? null : v.first) : v)
          ?.toString()
          .trim();
      if (s != null && s.isNotEmpty) return s;
    }
    for (final v in alt.values) {
      final s = (v is List ? (v.isEmpty ? null : v.first) : v)
          ?.toString()
          .trim();
      if (s != null && s.isNotEmpty) return s;
    }
    return null;
  }
}

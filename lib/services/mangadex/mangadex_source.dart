import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';

/// Nguồn MangaDex — API REST công khai, không cần auth để đọc.
class MangadexBackend {
  MangadexBackend({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String apiBase = 'https://api.mangadex.org';
  static const String coverBase = 'https://uploads.mangadex.org/covers';
  static const int pageSize = 20;

  /// Ngôn ngữ nội dung đang chọn (vi/en).
  MangaLang lang = MangaLang.vi;

  Map<String, String> _headers() => const {
        'Accept': 'application/json',
        // MangaDex yêu cầu define một User-Agent rõ ràng.
        'User-Agent': 'me-truyen-tranh/0.1 (dev; hackathon)',
      };

  /// Lấy JSON, quy về ApiException thân thiện nếu lỗi.
  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final res = await _client.get(uri, headers: _headers());
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException('Máy chủ trả về lỗi ${res.statusCode}.',
          statusCode: res.statusCode);
    }
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  // ------------------------------------------------------------------ Truyện

  /// Danh sách truyện theo [filter], phân trang 1-based.
  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1}) async {
    final q = <String, String>{
      'limit': '$pageSize',
      'offset': '${(page - 1) * pageSize}',
      'contentRating[]': 'safe',
      'contentRating[]': 'suggestive',
      'includes[]': 'cover_art',
      'order[${filter.sort.key}]': filter.sort.desc ? 'desc' : 'asc',
    };
    if (filter.status.value != null) q['status[]'] = filter.status.value!;
    if (filter.lang.code != null) {
      q['availableTranslatedLanguage[]'] = filter.lang.code!;
    }
    final uri = Uri.parse('$apiBase/manga').replace(queryParameters: q);
    final body = await _getJson(uri);
    final list = (body['data'] as List?) ?? const [];
    return list.map((e) => _mapManga(e as Map<String, dynamic>)).toList();
  }

  /// Tìm truyện theo từ khoá.
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    final filter = MangaFilter();
    final q = <String, String>{
      'limit': '$pageSize',
      'offset': '${(page - 1) * pageSize}',
      'contentRating[]': 'safe',
      'contentRating[]': 'suggestive',
      'includes[]': 'cover_art',
      'title': keyword,
    };
    if (filter.lang.code != null) {
      q['availableTranslatedLanguage[]'] = filter.lang.code!;
    }
    final uri = Uri.parse('$apiBase/manga').replace(queryParameters: q);
    final body = await _getJson(uri);
    final list = (body['data'] as List?) ?? const [];
    return list.map((e) => _mapManga(e as Map<String, dynamic>)).toList();
  }

  /// Chi tiết truyện (bìa lớn, tác giả, mô tả, thể loại, thống kê).
  Future<Manga> fetchMangaDetail(String id) async {
    final uri = Uri.parse('$apiBase/manga/$id').replace(
      queryParameters: {
        'includes[]': 'cover_art',
        'includes[]': 'author',
        'includes[]': 'artist',
      },
    );
    final body = await _getJson(uri);
    final data = body['data'] as Map<String, dynamic>;
    final manga = _mapManga(data);
    return manga;
  }

  /// Thống kê (theo dõi + đánh giá) theo id truyện.
  Future<(int, double)> fetchStats(String mangaId) async {
    try {
      final body = await _getJson(
        Uri.parse('$apiBase/statistics/manga/$mangaId'),
      );
      final stat = ((body['statistics'] as Map?) ?.[mangaId]) as Map?;
      final rating = ((stat?['rating'] as Map?)?['bayesian'] as num?)?.toDouble();
      final follows = (stat?['follows'] as num?)?.toInt();
      return (follows ?? 0, rating ?? 0);
    } on ApiException {
      return (0, 0);
    }
  }

  // ---------------------------------------------------------------- Chương

  /// Danh sách chương của truyện, theo thứ tự đọc.
  Future<List<Chapter>> fetchChapters(String mangaId) async {
    final q = <String, String>{
      'limit': '500',
      'translatedLanguage[]': lang.code ?? 'vi',
      'order[chapter]': 'asc',
      'contentRating[]': 'safe',
      'contentRating[]': 'suggestive',
    };
    final uri = Uri.parse('$apiBase/manga/$mangaId/feed')
        .replace(queryParameters: q);
    final body = await _getJson(uri);
    final list = (body['data'] as List?) ?? const [];
    return list.map((e) => _mapChapter(e as Map<String, dynamic>)).toList();
  }

  /// Trả về danh sách URL ảnh các trang của một chương (chất lượng full).
  Future<List<String>> fetchChapterPages(String chapterId) async {
    final body = await _getJson(Uri.parse('$apiBase/at-home/server/$chapterId'));
    final baseUrl = body['baseUrl'] as String;
    final ch = body['chapter'] as Map<String, dynamic>;
    final hash = ch['hash'] as String;
    final files = (ch['data'] as List).cast<String>();
    return files.map((f) => '$baseUrl/data/$hash/$f').toList();
  }

  // ----------------------------------------------------------------- Mapper

  Manga _mapManga(Map<String, dynamic> raw) {
    final id = raw['id'] as String;
    final attrs = (raw['attributes'] as Map<String, dynamic>?) ?? {};
    final relationships = (raw['relationships'] as List?) ?? const [];

    // Tiêu đề: ưu tiên ngôn ngữ đang chọn, rồi en, rồi khoá đầu tiên.
    final titles = (attrs['title'] as Map?)?.cast<String, dynamic>() ?? {};
    String title = _pickTitle(titles);
    if (title.isEmpty) {
      final alt = (attrs['altTitles'] as List?) ?? const [];
      for (final a in alt) {
        final m = (a as Map).cast<String, dynamic>();
        title = _pickTitle(m);
        if (title.isNotEmpty) break;
      }
    }

    // Mô tả: ưu tiên vi -> en.
    final descs = (attrs['description'] as Map?)?.cast<String, dynamic>() ?? {};
    String description = descs['vi']?.toString() ??
        descs['en']?.toString() ??
        descs.values.whereType<String>().firstOrNull ??
        '';

    // Tags -> thể loại (tên tiếng Anh).
    final genres = <String>[];
    for (final t in (attrs['tags'] as List?) ?? const []) {
      final name = ((t as Map)['attributes'] as Map?)?['name'] as Map?;
      final g = ((name as Map?)?.cast<String, dynamic>())?['en']?.toString();
      if (g != null && g.isNotEmpty) genres.add(g);
    }

    // Tác giả từ relationship author/artist.
    final authors = <String>[];
    for (final r in relationships) {
      final type = (r as Map)['type'] as String?;
      if (type == 'author' || type == 'artist') {
        final name = ((r['attributes'] as Map?)?['name'])?.toString();
        if (name != null && name.isNotEmpty) authors.add(name);
      }
    }

    // Bìa từ relation cover_art.
    String? coverName;
    for (final r in relationships) {
      final type = (r as Map)['type'] as String?;
      if (type == 'cover_art') {
        coverName = ((r['attributes'] as Map?)?['fileName'])?.toString();
        break;
      }
    }
    final coverUrl = coverName == null
        ? null
        : '$coverBase/$id/$coverName.512.jpg';

    return Manga(
      id: id,
      title: title,
      description: description,
      authors: authors,
      genres: genres,
      status: attrs['status']?.toString() ?? '',
      coverUrl: coverUrl,
      latestChapter: attrs['latestChapter']?.toString(),
      rating: (attrs['rating'] as num?)?.toDouble() ?? 0,
      year: (attrs['year'] as num?)?.toInt(),
    );
  }

  Chapter _mapChapter(Map<String, dynamic> raw) {
    final attrs = (raw['attributes'] as Map<String, dynamic>?) ?? {};
    return Chapter(
      id: raw['id'] as String,
      number: attrs['chapter']?.toString(),
      title: attrs['title']?.toString() ?? '',
      translatedLanguage: attrs['translatedLanguage']?.toString() ?? 'vi',
      publishAt: DateTime.tryParse(attrs['publishAt']?.toString() ?? ''),
      pageCount: (attrs['pages'] as num?)?.toInt() ?? 0,
    );
  }

  String _pickTitle(Map<String, dynamic> titles) {
    if (titles.isEmpty) return '';
    if (titles.containsKey('en')) return titles['en']!.toString().trim();
    final first = titles.entries.first.value?.toString().trim() ?? '';
    return first;
  }
}

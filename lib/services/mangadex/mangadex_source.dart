import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../source/source_backend.dart';

/// Nguồn MangaDex — API REST công khai, không cần auth để đọc.
class MangadexBackend extends SourceBackend {
  MangadexBackend({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String apiBase = 'https://api.mangadex.org';
  static const String coverBase = 'https://uploads.mangadex.org/covers';
  static const int pageSize = 20;

  /// API MangaDex phục vụ ảnh không chặn hotlink.
  @override
  String? get referer => null;

  /// API REST có param `order[followedCount]` nên ra được danh sách "Đọc nhiều".
  @override
  bool get supportsSort => true;

  /// Ngôn ngữ nội dung đang chọn (vi/en).
  MangaLang _lang = MangaLang.vi;

  @override
  void setLang(MangaLang lang) => _lang = lang;

  Map<String, String> _headers() => const {
    'Accept': 'application/json',
    'User-Agent': 'me-truyen-tranh/0.1 (dev; hackathon)',
  };

  /// Build query string cho phép param lặp (vd `contentRating[]` x2).
  static String _qs(List<(String, String)> pairs) => pairs
      .map(
        (e) =>
            '${Uri.encodeQueryComponent(e.$1)}'
            '=${Uri.encodeQueryComponent(e.$2)}',
      )
      .join('&');

  Future<Map<String, dynamic>> _getJson(
    String path, {
    List<(String, String)>? query,
  }) async {
    final qs = query == null || query.isEmpty ? '' : '?${_qs(query)}';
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

  List<(String, String)> _basePaging(int page, {int limit = pageSize}) => [
    ('limit', '$limit'),
    ('offset', '${(page - 1) * limit}'),
    ('contentRating[]', 'safe'),
    ('contentRating[]', 'suggestive'),
    ('includes[]', 'cover_art'),
  ];

  // ------------------------------------------------------------------ Truyện

  @override
  Future<List<Manga>> fetchManga(
    MangaFilter filter, {
    int page = 1,
    int limit = pageSize,
  }) async {
    final q = <(String, String)>[
      ..._basePaging(page, limit: limit),
      ('order[${filter.sort.key}]', filter.sort.desc ? 'desc' : 'asc'),
      if (filter.status.value != null) ('status[]', filter.status.value!),
      if (filter.lang.code != null)
        ('availableTranslatedLanguage[]', filter.lang.code!),
    ];
    final body = await _getJson('/manga', query: q);
    return _toMangaList(body);
  }

  @override
  Future<List<Manga>> searchManga(
    String keyword, {
    int page = 1,
    int limit = pageSize,
  }) async {
    final q = <(String, String)>[
      ..._basePaging(page, limit: limit),
      ('title', keyword),
      if (_lang.code != null) ('availableTranslatedLanguage[]', _lang.code!),
    ];
    final body = await _getJson('/manga', query: q);
    return _toMangaList(body);
  }

  /// Truyện cùng tác giả: endpoint `/manga` lọc theo `authors[]` + ngôn ngữ
  /// hiện hành, paging giống [fetchManga]. MangaDex override — các nguồn còn
  /// lại thừa hưởng `UnsupportedError` của `SourceBackend`.
  @override
  Future<List<Manga>> fetchMangaByAuthor(
    String authorId, {
    int page = 1,
    int limit = pageSize,
  }) async {
    final q = <(String, String)>[
      ..._basePaging(page, limit: limit),
      ('authors[]', authorId),
      if (_lang.code != null) ('availableTranslatedLanguage[]', _lang.code!),
    ];
    final body = await _getJson('/manga', query: q);
    return _toMangaList(body);
  }

  @override
  Future<Manga> fetchMangaDetail(String id) async {
    final body = await _getJson(
      '/manga/$id',
      query: [
        ('includes[]', 'cover_art'),
        ('includes[]', 'author'),
        ('includes[]', 'artist'),
      ],
    );
    return _mapManga(body['data'] as Map<String, dynamic>);
  }

  /// Thống kê (follows, đánh giá) theo id truyện.
  @override
  Future<(int, double)> fetchStats(String mangaId) async {
    try {
      final body = await _getJson('/statistics/manga/$mangaId');
      final stat = (body['statistics'] as Map?)?[mangaId] as Map?;
      final ratingMap = stat?['rating'];
      final rating = ratingMap is Map
          ? (ratingMap['bayesian'] as num?)?.toDouble() ?? 0.0
          : 0.0;
      final follows = (stat?['follows'] as num?)?.toInt() ?? 0;
      return (follows, rating);
    } on ApiException {
      return (0, 0.0);
    }
  }

  // ---------------------------------------------------------------- Chương

  @override
  Future<List<Chapter>> fetchChapters(String mangaId) async {
    final q = <(String, String)>[
      ('limit', '500'),
      ('translatedLanguage[]', _lang.code ?? 'vi'),
      ('order[chapter]', 'asc'),
      ('contentRating[]', 'safe'),
      ('contentRating[]', 'suggestive'),
    ];
    final body = await _getJson('/manga/$mangaId/feed', query: q);
    return _toChapterList(body);
  }

  @override
  Future<List<String>> fetchChapterPages(String chapterId) async {
    final body = await _getJson('/at-home/server/$chapterId');
    final baseUrl = body['baseUrl'] as String;
    final ch = body['chapter'] as Map<String, dynamic>;
    final hash = ch['hash'] as String;
    final files = (ch['data'] as List).cast<String>();
    return files.map((f) => '$baseUrl/data/$hash/$f').toList();
  }

  // ----------------------------------------------------------------- Mapper

  List<Manga> _toMangaList(Map<String, dynamic> body) {
    final list = (body['data'] as List?) ?? const [];
    return list.map((e) => _mapManga(e as Map<String, dynamic>)).toList();
  }

  List<Chapter> _toChapterList(Map<String, dynamic> body) {
    final list = (body['data'] as List?) ?? const [];
    return list.map((e) => _mapChapter(e as Map<String, dynamic>)).toList();
  }

  Manga _mapManga(Map<String, dynamic> raw) {
    final id = raw['id'] as String;
    final attrs = (raw['attributes'] as Map<String, dynamic>?) ?? {};
    final relationships = (raw['relationships'] as List?) ?? const [];

    final titles = (attrs['title'] as Map?)?.cast<String, dynamic>() ?? {};
    String title = _pickTitle(titles);
    if (title.isEmpty) {
      for (final a in (attrs['altTitles'] as List?) ?? const []) {
        title = _pickTitle((a as Map).cast<String, dynamic>());
        if (title.isNotEmpty) break;
      }
    }

    final descs = (attrs['description'] as Map?)?.cast<String, dynamic>() ?? {};
    String description =
        descs['vi']?.toString() ??
        descs['en']?.toString() ??
        _firstLangValue(descs);

    final genres = <String>[];
    for (final t in (attrs['tags'] as List?) ?? const []) {
      final tAttrs = (t as Map)['attributes'];
      final name = tAttrs is Map ? tAttrs['name'] : null;
      if (name is Map) {
        final g = _firstLangValue(name.cast<String, dynamic>());
        if (g.isNotEmpty) genres.add(g);
      }
    }

    final authors = <String>[];
    // Giữ cả author + artist trong danh sách tên như trước; UUID chỉ lấy của
    // author (người viết) làm `authorId` để tra dòng "cùng tác giả".
    String? authorId;
    for (final r in relationships) {
      final rel = r as Map;
      final type = rel['type'] as String?;
      if (type == 'author' || type == 'artist') {
        if (type == 'author' && authorId == null) {
          final id = rel['id']?.toString();
          if (id != null && id.isNotEmpty) authorId = id;
        }
        final n = ((rel['attributes'] as Map?)?['name'])?.toString();
        if (n != null && n.isNotEmpty) authors.add(n);
      }
    }

    String? coverName;
    for (final r in relationships) {
      if ((r as Map)['type'] == 'cover_art') {
        coverName = ((r['attributes'] as Map?)?['fileName'])?.toString();
        break;
      }
    }

    return Manga(
      id: id,
      title: title,
      description: description,
      authors: authors,
      genres: genres,
      status: attrs['status']?.toString() ?? '',
      coverUrl: coverName == null ? null : '$coverBase/$id/$coverName.512.jpg',
      latestChapter: attrs['latestChapter']?.toString(),
      rating: (attrs['rating'] as num?)?.toDouble() ?? 0,
      year: (attrs['year'] as num?)?.toInt(),
      authorId: authorId,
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
    return _firstLangValue(titles).trim();
  }

  /// Lấy giá trị ngôn ngữ đầu tiên không rỗng.
  String _firstLangValue(Map<String, dynamic> map) {
    for (final v in map.values) {
      final s = v?.toString().trim();
      if (s != null && s.isNotEmpty) return s;
    }
    return '';
  }
}

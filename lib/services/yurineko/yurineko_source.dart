import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../source/chapter_order.dart';
import '../source/source_backend.dart';

/// Nguồn Yurineko — JSON API list/detail + ảnh trang mã hoá XOR.
///
/// API (đã probe 2026-08-25, spec `goal-10-nguon-moi.md`):
/// - list:   `GET /api/v1/mangas?page=N` (chú ý **số nhiều** `mangas`)
/// - detail: `GET /api/v1/mangas/{id}`
/// - chương: `GET /api/v1/mangas/{id}/chapters` (mới → cũ, chuẩn hoá `oldestFirst`)
/// - tìm:    `GET /api/v1/mangas?search=<kw>&page=N` (xem [searchManga])
///
/// Điểm khó là **ảnh trang**: tải phải kèm header `X-Ik: {imgKey}` (thiếu → 403)
/// và bytes về bị **XOR** (`out[i] = raw[i] ^ key[i % 16]`, key = 16 bytes hex của
/// imgKey). Pipeline ảnh hiện tại của app (reader/download) chỉ có Referer toàn
/// cục, chưa có đường gửi `X-Ik` + giải mã XOR — đọc ghi chú [xorDecode] và
/// [fetchDecodedImage].
class YurinekoBackend extends SourceBackend {
  YurinekoBackend({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Base host cho API và ảnh tương đối.
  static const String baseHost = 'https://yurinekoz.com';

  static const String _apiBase = '$baseHost/api/v1';

  /// Ảnh yurineko cần header riêng `X-Ik` (kèm imgKey từng chương), không phải
  /// Referer nóng. `ImageHeaders`/`downloadImageHeaders()` hiện chỉ hỗ trợ một
  /// Referer toàn cục nên không đủ cho nguồn này — để `null`, chủ động không
  /// giả vờ gửi Referer, phần ảnh thật xử lý ở [fetchDecodedImage].
  @override
  String? get referer => null;

  Map<String, String> _headers() => const {
    'Accept': 'application/json',
    'User-Agent': 'me-truyen-tranh/0.1 (dev; hackathon)',
  };

  /// GET JSON, ném [ApiException] nếu không phải 2xx. [path] là tương đối so
  /// với `baseHost` (bắt đầu `/`) — y như `suicaodex_source.dart` (web/mosaic
  /// JSON API cùng cấu trúc mapper).
  Future<Map<String, dynamic>> _getJson(
    String path, {
    List<(String, String)>? query,
  }) async {
    final uri = Uri.parse('$_apiBase$path').replace(
      queryParameters: query == null || query.isEmpty
          ? null
          : {for (final q in query) q.$1: q.$2},
    );
    final res = await _client.get(uri, headers: _headers());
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
    final body = await _getJson('/mangas', query: [('page', '$page')]);
    return _toMangaList(body);
  }

  @override
  Future<List<Manga>> searchManga(String keyword, {int page = 1}) async {
    // TODO(BE): yurineko search chưa verify — chưa xác nhận `/api/v1/mangas`
    // có hỗ trợ `?search=` không. Tạm gọi như spec, nếu API báo lỗi thì trả rỗng.
    try {
      final body = await _getJson(
        '/mangas',
        query: [('search', keyword), ('page', '$page')],
      );
      return _toMangaList(body);
    } on ApiException {
      return const [];
    }
  }

  @override
  Future<Manga> fetchMangaDetail(String id) async {
    final body = await _getJson('/mangas/$id');
    return _mapManga(_unwrapData(body));
  }

  @override
  Future<(int, double)> fetchStats(String id) async => (0, 0.0);

  // ---------------------------------------------------------------- Chương

  @override
  Future<List<Chapter>> fetchChapters(String mangaId) async {
    final body = await _getJson('/mangas/$mangaId/chapters');
    final list = _dataList(body);
    final chapters = list
        .map((e) => _mapChapter(e as Map<String, dynamic>))
        .toList();
    // API trả mới → cũ; chuẩn hoá về cũ → mới theo hợp đồng `SourceBackend`.
    return oldestFirst(chapters);
  }

  // -------------------------------------------------------------- Trang ảnh

  /// Trang ảnh của chương — ưu tiên JSON API, fallback HTML scrape.
  ///
  /// Trả về danh sách **URL tương đối hoặc tuyệt đối** của ảnh từ API. Do ảnh
  /// yurineko cần `X-Ik` + XOR nên URL trần không tải được bằng pipeline cũ —
  /// reader/Download cần gọi [fetchDecodedImage]. URL trả về ở đây dùng để đếm
  /// trang / cache, còn pixels thật phải đi qua [fetchDecodedImage].
  @override
  Future<List<String>> fetchChapterPages(String chapterId) async {
    return (await fetchChapterImageSpec(chapterId)).urls;
  }

  /// Thông tin ảnh trang của chương: [imgKey] (chìa XOR, rút từ HTML) + danh
  /// sách [urls]. Đây là lối người gọi (reader/download) dùng để tải ảnh thật:
  /// với mỗi `url`, gọi [fetchDecodedImage] kèm [imgKey].
  ///
  /// TODO(BE): reader/DownloadManager chưa có đường để gửi header X-Ik + giải mã
  /// XOR — hiện pipeline ảnh chỉ có Referer toàn cục. Khi coordinator nối tầng
  /// này thì gọi đây cho nguồn yurineko.
  Future<ChapterImageSpec> fetchChapterImageSpec(String chapterId) async {
    // a) JSON API trả `images[]` URL.
    try {
      final body = await _getJson('/chapters/$chapterId');
      final images = _extractImages(_unwrapData(body));
      if (images.isNotEmpty) {
        return ChapterImageSpec(imgKey: null, urls: images.cast<String>());
      }
    } on ApiException {
      // rơi xuống HTML nếu API 404 — thời điểm probe không có endpoint này.
    }

    // b) HTML: imgKey + images[] từ RSC payload.
    return _specFromHtml(chapterId);
  }

  /// Đọc HTML trang chương, rút `imgKey` (32 hex) và mảng `images` (mảng có
  /// `[0].url` bắt đầu `/api/img`), ảnh tương đối so với `baseHost`.
  Future<ChapterImageSpec> _specFromHtml(String chapterId) async {
    final page = Uri.parse('$baseHost/$chapterId');
    final res = await _client.get(page, headers: _headers());
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        'Không đọc được trang chương ${res.statusCode}.',
        statusCode: res.statusCode,
      );
    }
    final html = utf8.decode(res.bodyBytes);
    final imgKey = _imgKeyFromHtml(html);
    final urls = _imageUrlsFromHtml(html);
    if (imgKey == null || urls.isEmpty) {
      throw ApiException('Không tìm thấy imgKey/images trong trang chương.');
    }
    return ChapterImageSpec(imgKey: imgKey, urls: urls);
  }

  /// Rút 32-char imgKey hex từ payload RSC — IMGX/yurineko nhúng key dạng chuỗi
  /// 32 hex trong script; pattern này được bắt đúng lúc probe.
  static String? _imgKeyFromHtml(String html) =>
      RegExp(r'[0-9a-fA-F]{32}').firstMatch(html)?.group(0);

  /// Rút các URL ảnh của trang — những `"url"` có giá trị bắt đầu `/api/img`
  /// (relative so với `baseHost`). Quét toàn bộ và lấy theo thứ tự xuất hiện:
  /// mảng images nằm liền nhau nên thứ tự đúng là thứ tự trang.
  static List<String> _imageUrlsFromHtml(String html) {
    final urls = <String>[];
    final urlRe = RegExp(r'"url"\s*:\s*"([^"]+)"');
    for (final m in urlRe.allMatches(html)) {
      final u = m.group(1);
      if (u != null && u.startsWith('/api/img')) urls.add(u);
    }
    return urls;
  }

  /// `out[i] = raw[i] ^ key[i % 16]` — key = 16 bytes decode hex của [imgKeyHex]
  /// (chuỗi 32 hex). Một chiều dùng lại cho cả mã hoá lẫn giải mã (XOR đối xứng).
  ///
  /// Công khai để test đơn vị trực tiếp và cho tầng reader/download dùng khi có
  /// đường nối `X-Ik`. key là 16 byte; raw chẵn/lẻ tỉ lệ với độ dài.
  Uint8List xorDecode(Uint8List raw, String imgKeyHex) {
    final key = _hexKey(imgKeyHex);
    final out = Uint8List(raw.length);
    for (var i = 0; i < raw.length; i++) {
      out[i] = raw[i] ^ key[i % 16];
    }
    return out;
  }

  Uint8List _hexKey(String hex) {
    final h = hex.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
    final n = h.length ~/ 2;
    final bytes = Uint8List(n);
    for (var i = 0; i < n; i++) {
      bytes[i] = int.parse(h.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return bytes;
  }

  /// Tải một ảnh trang (kèm header `X-Ik`) rồi giải mã XOR về bytes ảnh thật.
  ///
  /// Đây là lối đọc được pixels của yurineko. [url] có thể tương đối
  /// (`/api/img/...`) hoặc tuyệt đối — chuẩn hoá về `baseHost` trước khi tải.
  Future<Uint8List> fetchDecodedImage(String url, String imgKeyHex) async {
    final path = url.startsWith('http') ? url : '$baseHost$url';
    final res = await _client.get(
      Uri.parse(path),
      headers: {'X-Ik': imgKeyHex, ..._headers()},
    );
    if (res.statusCode != 200) {
      throw ApiException(
        'Tải ảnh thất bại ${res.statusCode}.',
        statusCode: res.statusCode,
      );
    }
    return xorDecode(res.bodyBytes, imgKeyHex);
  }

  // ----------------------------------------------------------------- Mapper

  Map<String, dynamic> _unwrapData(Map<String, dynamic> body) {
    final data = body['data'];
    return data is Map<String, dynamic> ? data : body;
  }

  List<dynamic> _dataList(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is List) return data;
    return (data is Map && data['items'] is List)
        ? data['items'] as List
        : const [];
  }

  List<dynamic> _extractImages(Map<String, dynamic> body) {
    for (final key in ['images', 'images_url', 'pages', 'data']) {
      final v = body[key];
      if (v is List) {
        final urls = <String>[];
        for (final e in v) {
          if (e is String) {
            urls.add(e);
          } else if (e is Map && e['url'] is String) {
            urls.add(e['url'] as String);
          }
        }
        if (urls.isNotEmpty) return urls;
      }
    }
    return const [];
  }

  List<Manga> _toMangaList(Map<String, dynamic> body) {
    final list = _dataList(body);
    return list.map((e) => _mapManga(e as Map<String, dynamic>)).toList();
  }

  /// Chuẩn hoá `thumbnailUrl`: yurineko **lẫn 2 dạng** — giữ nguyên URL tuyệt
  /// đối, prefix `baseHost` cho URL tương đối (`/...`).
  String _absThumb(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    if (raw.startsWith('http')) return raw;
    if (raw.startsWith('//')) return 'https:$raw';
    if (raw.startsWith('/')) return '$baseHost$raw';
    return '$baseHost/$raw';
  }

  Manga _mapManga(Map<String, dynamic> raw) {
    // Thử nhiều đường: field trần hoặc lồng `attributes` (schema kiểu WeebDex).
    final a = raw['attributes'] is Map
        ? raw['attributes'] as Map<String, dynamic>
        : raw;

    final id =
        raw['id']?.toString() ??
        a['slug']?.toString() ??
        a['id']?.toString() ??
        '';
    final title = (raw['title'] ?? a['title'] ?? a['name'] ?? '').toString();

    final description =
        (raw['description'] ?? a['description'] ?? a['summary'] ?? '')
            .toString();

    final genres = <String>[];
    final g = a['genres'] ?? a['tags'] ?? raw['genres'];
    if (g is List) {
      for (final item in g) {
        final name = item is Map
            ? (item['name'] ?? item['title'] ?? '').toString()
            : item.toString();
        if (name.isNotEmpty && !genres.contains(name)) genres.add(name);
      }
    } else if (g is String && g.isNotEmpty) {
      genres.addAll(
        g.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty),
      );
    }

    final authors = <String>[];
    final au = a['authors'] ?? a['author'] ?? raw['authors'];
    if (au is List) {
      for (final item in au) {
        final name = item is Map
            ? (item['name'] ?? '').toString()
            : item.toString();
        if (name.isNotEmpty && !authors.contains(name)) authors.add(name);
      }
    } else if (au is String && au.isNotEmpty) {
      authors.add(au);
    }

    final cover =
        raw['thumbnailUrl'] ??
        a['thumbnailUrl'] ??
        a['cover'] ??
        a['coverUrl'] ??
        raw['coverUrl'];

    return Manga(
      id: id,
      title: title,
      description: description,
      authors: authors,
      genres: genres,
      status: (a['status'] ?? raw['status'] ?? '').toString(),
      coverUrl: cover == null ? null : _absThumb(cover.toString()),
      latestChapter: (a['latestChapter'] ?? raw['latestChapter'])?.toString(),
      rating: ((a['rating'] ?? raw['rating']) as num?)?.toDouble() ?? 0,
      year: ((a['year'] ?? raw['year']) as num?)?.toInt(),
    );
  }

  Chapter _mapChapter(Map<String, dynamic> raw) {
    final a = raw['attributes'] is Map
        ? raw['attributes'] as Map<String, dynamic>
        : raw;
    final id =
        raw['id']?.toString() ??
        raw['chapterId']?.toString() ??
        a['id']?.toString() ??
        '';
    final number = (raw['number'] ?? a['number'] ?? a['chapterNumber'])
        ?.toString();
    final title = (raw['title'] ?? a['title'] ?? '').toString();
    final pageCount =
        ((raw['pageCount'] ?? a['pageCount'] ?? raw['pages']) as num?)
            ?.toInt() ??
        0;
    return Chapter(
      id: id,
      number: number,
      title: title,
      pageCount: pageCount,
      publishAt: DateTime.tryParse(
        (raw['publishAt'] ?? a['publishAt'] ?? '').toString(),
      ),
    );
  }
}

/// Thông tin ảnh trang của một chương Yurineko.
///
/// [urls] là danh sách URL ảnh (tương đối `/api/img/...` nếu lấy từ HTML, tuyệt
/// đối nếu JSON API). [imgKey] là chìa XOR 32-hex — `null` khi ảnh lấy từ JSON
/// API (không cần giải mã); khi khác `null`, mỗi ảnh phải tải kèm header
/// `X-Ik: {imgKey}` và giải mã bằng [YurinekoBackend.xorDecode] (hoặc dùng
/// [YurinekoBackend.fetchDecodedImage]).
class ChapterImageSpec {
  final String? imgKey;
  final List<String> urls;

  const ChapterImageSpec({required this.imgKey, required this.urls});
}

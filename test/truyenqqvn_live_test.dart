import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/download/download_manager.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/source/image_headers.dart';

/// Mạng thật cho nguồn TruyenQQ.vn. Tách khỏi suite mặc định bằng tag `live`
/// (`dart_test.yaml`); chạy riêng:
/// `flutter test test/truyenqqvn_live_test.dart --tags live --run-skipped`.
///
/// CDN `cc3t.net` **chặn hotlink** (thiếu Referer là 403 text/html) nên chặng
/// cuối bắt buộc phải tải một ảnh bằng đúng header app dùng
/// (`downloadImageHeaders`) — mới kiểm chứng được referer đúng host.
void main() {
  tearDown(() => ImageHeaders.instance.referer.value = null);

  test(
    'live truyenqqvn: danh sách → chi tiết → chương → tải được ảnh',
    () async {
      const t = Duration(seconds: 30);
      final api = MangaApi()..restoreSource('truyenqqvn');
      expect(api.source.id, 'truyenqqvn');

      final list = await api.fetchManga(const MangaFilter()).timeout(t);
      expect(list, isNotEmpty, reason: 'danh sách rỗng — sai trang liệt kê?');
      final first = list.first;
      expect(first.id, isNotEmpty);
      expect(first.title, isNotEmpty);
      expect(first.coverUrl, startsWith('http'));

      final detail = await api.fetchMangaDetail(first.id).timeout(t);
      expect(detail.title, isNotEmpty);

      final chapters = await api.fetchChapters(first.id).timeout(t);
      expect(chapters, isNotEmpty, reason: 'chương rỗng');

      final pages = await api.fetchChapterPages(chapters.first.id).timeout(t);
      expect(pages, isNotEmpty, reason: 'trang rỗng');
      expect(pages.first, startsWith('http'));

      final headers = downloadImageHeaders();
      expect(
        headers['Referer'],
        'https://${api.source.host}/',
        reason: 'referer phải đúng origin đang đọc',
      );
      final img = await http
          .get(Uri.parse(pages.first), headers: headers)
          .timeout(t);
      expect(
        img.statusCode,
        200,
        reason:
            'ảnh ${pages.first} trả ${img.statusCode} với header $headers — '
            'thiếu/sai Referer là 403 và app chỉ hiện trang trắng',
      );
      expect(img.bodyBytes, isNotEmpty);
    },
    timeout: const Timeout(Duration(seconds: 120)),
    tags: ['live'],
  );
}

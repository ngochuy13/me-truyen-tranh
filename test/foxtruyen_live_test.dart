import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/download/download_manager.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/source/image_headers.dart';

/// Mạng thật cho nguồn FoxTruyen. Tách khỏi suite mặc định bằng tag `live`
/// (`dart_test.yaml`); chạy riêng:
/// `flutter test test/foxtruyen_live_test.dart --tags live --run-skipped`.
///
/// Test offline không bắt được 403 hotlink (CDN chỉ chặn khi có request thật)
/// nên chặng cuối ở đây là **tải một ảnh** bằng đúng header app dùng
/// (`downloadImageHeaders`), không chỉ parse HTML.
///
/// Cố ý **không** gọi `useCleanSourceState()`: binding đó ép mọi request HTTP
/// trả 400 mà không ra mạng — file này xanh/đỏ vì binding chứ không vì nguồn.
void main() {
  tearDown(() => ImageHeaders.instance.referer.value = null);

  test(
    'live foxtruyen: danh sách → chi tiết → chương → tải được ảnh',
    () async {
      const t = Duration(seconds: 30);
      final api = MangaApi()..restoreSource('foxtruyen');
      expect(api.source.id, 'foxtruyen', reason: 'nguồn chưa đăng ký backend');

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

  test(
    'live foxtruyen: search có token',
    () async {
      final r = await MangaApi()
          .searchManga('dragon')
          .timeout(const Duration(seconds: 30));
      expect(r, isNotEmpty);
    },
    timeout: const Timeout(Duration(seconds: 60)),
    tags: ['live'],
  );
}

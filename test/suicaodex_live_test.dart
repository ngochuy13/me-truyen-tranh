import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/download/download_manager.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';

/// Mạng thật cho nguồn SuicaoDex. Tách khỏi suite mặc định bằng tag `live`
/// (`dart_test.yaml`); chạy riêng:
/// `flutter test test/suicaodex_live_test.dart --tags live --run-skipped`.
///
/// Test offline không bắt được ảnh thật, nên chặng cuối là **tải một ảnh** bằng
/// đúng header app dùng (`downloadImageHeaders`) — suicaodex không cần Referer.
///
/// Cố ý **không** gọi `useCleanSourceState()` — binding đó ép mọi request HTTP
/// trả 400 mà không ra mạng.
void main() {
  test(
    'live suicaodex: danh sách → chi tiết → chương → tải được ảnh',
    () async {
      const t = Duration(seconds: 30);
      final api = MangaApi()..restoreSource('suicaodex');
      expect(api.source.id, 'suicaodex', reason: 'nguồn chưa đăng ký backend');

      final list = await api.fetchManga(const MangaFilter()).timeout(t);
      expect(list, isNotEmpty, reason: 'danh sách rỗng — sai URL list?');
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
      final img = await http
          .get(Uri.parse(pages.first), headers: headers)
          .timeout(t);
      expect(
        img.statusCode,
        200,
        reason: 'ảnh ${pages.first} trả ${img.statusCode} với header $headers',
      );
      expect(img.bodyBytes, isNotEmpty);
    },
    timeout: const Timeout(Duration(seconds: 120)),
    tags: ['live'],
  );

  test(
    'live suicaodex: search param title ra kết quả',
    () async {
      final r = await MangaApi()
          .searchManga('darwin')
          .timeout(const Duration(seconds: 30));
      expect(r, isNotEmpty);
    },
    timeout: const Timeout(Duration(seconds: 60)),
    tags: ['live'],
  );
}

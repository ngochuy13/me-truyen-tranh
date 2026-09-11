import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/download/download_manager.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';

/// Mạng thật cho nguồn Thế Giới Truyện — tách khỏi suite mặc định bằng tag
/// `live` (`dart_test.yaml`); chạy riêng:
/// `flutter test test/thegioitruyen_live_test.dart --tags live --run-skipped`.
///
/// Test offline không bắt được hành vi thật (proxy ảnh, entity decode), nên ở
/// đây đi trọn chuỗi: list → detail → chương → trang đọc → tải được ảnh.
///
/// Cố ý **không** gọi `useCleanSourceState()` để ra mạng thật.
void main() {
  test(
    'live thegioitruyen: list → detail → chương → trang đọc → tải được ảnh',
    () async {
      const t = Duration(seconds: 30);
      final api = MangaApi()..restoreSource('thegioitruyen');
      expect(
        api.source.id,
        'thegioitruyen',
        reason: 'nguồn chưa đăng ký backend',
      );

      final list = await api.fetchManga(const MangaFilter()).timeout(t);
      expect(list, isNotEmpty, reason: 'danh sách rỗng — archive lỗi?');
      expect(list.first.id, isNotEmpty);
      expect(list.first.title, isNotEmpty);
      expect(list.first.coverUrl, startsWith('http'));

      final detail = await api.fetchMangaDetail(list.first.id).timeout(t);
      expect(detail.title, isNotEmpty);

      final chapters = await api.fetchChapters(list.first.id).timeout(t);
      expect(chapters, isNotEmpty, reason: 'chương rỗng — chưa parse tgt-chapter-item?');
      expect(chapters.first.id, contains('/chap-'));

      final pages = await api.fetchChapterPages(chapters.first.id).timeout(t);
      expect(pages, isNotEmpty, reason: 'trang rỗng — proxy ảnh?');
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
}

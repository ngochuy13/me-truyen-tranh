import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/services/comick/comick_source.dart';
import 'package:me_truyen_tranh/services/download/download_manager.dart';
import 'package:me_truyen_tranh/services/source/image_headers.dart';

/// Mạng thật cho nguồn ComicK. Tách khỏi suite mặc định bằng tag `live`
/// (`dart_test.yaml`); chạy riêng:
/// `flutter test test/comick_live_test.dart --tags live --run-skipped`.
///
/// CDN `cdn*.comicknew.pictures` **chặn hotlink** (thiếu Referer là 403
/// Cloudflare) và có rate-limit 429 thật — chặng cuối tải một ảnh bằng đúng
/// header app dùng (`downloadImageHeaders`) để kiểm chứng referer đúng origin.
///
/// `comick` chưa đăng ký trong catalog (coordinator cấu hình registry riêng)
/// nên test dùng backend trực tiếp thay vì `MangaApi().restoreSource(...)`.
void main() {
  tearDown(() => ImageHeaders.instance.referer.value = null);

  test(
    'live comick: list → detail → chương → tải được ảnh (Referer)',
    () async {
      const t = Duration(seconds: 30);
      final bk = ComickBackend();
      expect(bk.referer, 'https://comick.live/');

      final list = await bk.fetchManga(const MangaFilter()).timeout(t);
      expect(list, isNotEmpty, reason: 'danh sách rỗng — sai URL feed?');
      final first = list.first;
      expect(first.id, isNotEmpty);
      expect(first.title, isNotEmpty);
      expect(first.coverUrl, startsWith('http'));

      // Feed "mới cập nhật" trộn nhiều ngôn ngữ — chọn truyện đầu tiên thực
      // sự có chương tiếng Việt (đọc được) thay vì đoán mù item đầu tiên.
      // Fallback cuối: `00-solo-leveling` là truyện có chương vi ổn định đã
      // xác minh. Dùng `Manga(id: id)` thay vì item feed vì detail lấy từ
      // `chapter.comic` (không cần trường feed nào).
      final candidates = <Manga>[
        ...list.take(8),
        const Manga(id: '00-solo-leveling', title: 'Solo Leveling'),
      ];
      Manga? detail;
      List<Chapter>? chapters;
      for (final m in candidates) {
        try {
          final d = await bk.fetchMangaDetail(m.id).timeout(t);
          final chs = await bk.fetchChapters(m.id).timeout(t);
          if (d.title.isNotEmpty && chs.isNotEmpty) {
            detail = d;
            chapters = chs;
            break;
          }
        } on ApiException {
          // Truyện không có bản vi trong trang đầu — thử kế tiếp.
        }
      }
      expect(
        detail,
        isNotNull,
        reason: 'không có truyện nào trong feed có chương tiếng Việt',
      );
      expect(chapters, isNotEmpty, reason: 'chương rỗng — lang=vi sai?');

      final pages = await bk.fetchChapterPages(chapters!.first.id).timeout(t);
      expect(pages, isNotEmpty, reason: 'trang rỗng — chapter.images[] sai?');
      expect(pages.first, startsWith('http'));

      // Giả lập MangaApi cập nhật referer theo nguồn đang chọn, rồi lấy header
      // đúng như app dùng khi tải ảnh.
      ImageHeaders.instance.referer.value = bk.referer;
      final headers = downloadImageHeaders();
      expect(headers['Referer'], 'https://comick.live/');

      final img = await http
          .get(Uri.parse(pages.first), headers: headers)
          .timeout(t);
      expect(
        img.statusCode,
        200,
        reason:
            'ảnh ${pages.first} trả ${img.statusCode} với header $headers — '
            'thiếu Referer là 403; 429 = rate-limit cần backoff',
      );
      expect(img.bodyBytes, isNotEmpty);
    },
    timeout: const Timeout(Duration(seconds: 120)),
    tags: ['live'],
  );
}

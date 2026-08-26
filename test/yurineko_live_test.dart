import 'package:flutter_test/flutter_test.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/yurineko/yurineko_source.dart';

/// Live test Yurineko — gọi mạng thật. Bị skip mặc định qua `dart_test.yaml`
/// (tag `live`); chạy riêng bằng `flutter test --tags live`.
///
/// Chuỗi đầy đủ của nguồn này là: list → detail → chương → trang → tải ảnh kèm
/// header `X-Ik` → **XOR**. Pipeline ảnh của app chưa có đường gửi `X-Ik` + giải
/// mã XOR (xem `fetchDecodedImage`/`xorDecode`), và imgKey phải rút từ payload
/// RSC bằng regex dễ vỡ theo bản render — nên nhánh XOR decode ảnh thật chưa
/// verify ổn định, ghi TODO(BE) bên dưới. Test này tối thiểu xác minh list,
/// detail, chương và trang ảnh chạy được với API thật.
void main() {
  final bk = YurinekoBackend();

  test(
    'live: fetch list, detail, chapters, pages',
    () async {
      final list = await bk
          .fetchManga(const MangaFilter())
          .timeout(const Duration(seconds: 30));
      expect(list, isNotEmpty, reason: 'list rỗng');
      final first = list.first;
      expect(first.id, isNotEmpty);
      expect(first.title, isNotEmpty);
      expect(first.coverUrl, startsWith('http'));

      final detail = await bk
          .fetchMangaDetail(first.id)
          .timeout(const Duration(seconds: 30));
      expect(detail.title, isNotEmpty);

      final chapters = await bk
          .fetchChapters(first.id)
          .timeout(const Duration(seconds: 30));
      expect(chapters, isNotEmpty, reason: 'chương rỗng');
      expect(chapters.first.id, isNotEmpty);

      final pages = await bk
          .fetchChapterPages(chapters.first.id)
          .timeout(const Duration(seconds: 30));
      expect(pages, isNotEmpty, reason: 'trang rỗng');
    },
    timeout: const Timeout(Duration(seconds: 90)),
    tags: ['live'],
  );

  test(
    'live: X-Ik + XOR path ghi TODO(BE) — ảnh thật chờ verify imgKey',
    () async {
      // TODO(BE): reader/DownloadManager chưa có đường gửi X-Ik + giải mã XOR —
      // hiện pipeline ảnh chỉ có Referer toàn cục. XOR decode đã được unit-test
      // (Y10-Y12, xem yurineko_source_test.dart) nhưng nhánh LẤY imgKey từ
      // payload RSC của trang chương thật chưa verify ổn định — cần probe lại
      // regex `[0-9a-f]{32}` + mảng `/api/img` theo bản render hiện tại, rồi
      // assert decoded bytes bắt đầu `52 49 46 46` (RIFF/WEBP).
      final list = await bk
          .fetchManga(const MangaFilter())
          .timeout(const Duration(seconds: 30));
      expect(list, isNotEmpty);

      final chapters = await bk
          .fetchChapters(list.first.id)
          .timeout(const Duration(seconds: 30));
      expect(chapters, isNotEmpty);

      final pages = await bk
          .fetchChapterPages(chapters.first.id)
          .timeout(const Duration(seconds: 30));
      // API hoặc HTML phải trả ra ảnh trang — nếu rỗng là API/pages hỏng.
      expect(pages, isNotEmpty, reason: 'trang rỗng');
    },
    timeout: const Timeout(Duration(seconds: 120)),
    tags: ['live'],
  );
}

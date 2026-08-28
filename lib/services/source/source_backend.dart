import 'package:flutter/foundation.dart';

import '../../models/api_types.dart';
import '../../models/chapter.dart';
import '../../models/manga.dart';

/// Hợp đồng backend nguồn truyện — mỗi nguồn (MangaDex, TruyenQQ, …) triển
/// khai riêng, `MangaApi` chỉ chuyển tiếp theo nguồn đang chọn.
abstract class SourceBackend {
  /// Nguồn này có live hay không (mirror `NovelBackend.healthy` của chu).
  ///
  /// `false` khi một request mạng gần đây **không** thu được phản hồi (timeout,
  /// không kết nối được host). `MangaApi` bọc mọi lời gọi để cập nhật cờ này:
  /// có phản hồi khác rỗng (kể cả 4xx/5xx nghĩa là host còn sống) → `true`
  /// về lại ngay request kế tiếp. Mỗi backend là một instance sống đúng nguồn,
  /// nên đổi nguồn (build backend mới) cờ tự về `true`.
  ///
  /// UI đọc qua `MangaApi.sourceHealthy` để báo "nguồn có vẻ lỗi" chứ không tự
  /// âm thầm chuyển nguồn khác.
  final ValueNotifier<bool> healthy = ValueNotifier(true);

  Future<List<Manga>> fetchManga(MangaFilter filter, {int page = 1});
  Future<List<Manga>> searchManga(String keyword, {int page = 1});
  Future<Manga> fetchMangaDetail(String id);
  Future<(int, double)> fetchStats(String id);

  /// Truyện cùng tác giả, dùng cho dòng "Cùng tác giả" ở màn chi tiết.
  ///
  /// Mặc định ném `UnsupportedError` — hầu hết nguồn scrape không truy vấn
  /// được theo tác giả, nên chỉ nguồn nào biết làm mới override. `detail_page`
  /// bọc lời gọi này trong try/catch (kèm lỗi từ nguồn khác) để dòng phụ này
  /// không bao giờ làm sập màn.
  Future<List<Manga>> fetchMangaByAuthor(String authorId) {
    throw UnsupportedError('Nguồn này chưa hỗ trợ tra truyện theo tác giả.');
  }

  /// Danh sách chương theo thứ tự **cũ → mới** (`first` = chương 1).
  ///
  /// UI dựa hẳn vào thứ tự này: "Đọc từ đầu" lấy `first`, trình đọc coi
  /// `index + 1` là chương sau, và lịch sử đọc lưu theo index. Nguồn nào
  /// liệt kê ngược thì chuẩn hoá bằng `oldestFirst` (`chapter_order.dart`).
  Future<List<Chapter>> fetchChapters(String id);
  Future<List<String>> fetchChapterPages(String chapterId);

  /// Referer bắt buộc khi tải ảnh — CDN của nhiều nguồn chặn hotlink, thiếu
  /// header là ảnh 403 trắng màn mà không exception, không log.
  ///
  /// Cố tình **không có mặc định**: nguồn nào không cần thì phải tự viết
  /// `=> null`. Quên khai báo là lỗi biên dịch ngay, thay vì một nguồn mới im
  /// lặng chạy sai cho tới khi có người mở đúng truyện đó.
  String? get referer;

  /// Đổi ngôn ngữ nội dung. No-op mặc định: chỉ nguồn đa ngữ (MangaDex) mới
  /// override — nguồn một-ngôn-ngữ bỏ qua mà không cần biết tới lời gọi này.
  void setLang(MangaLang lang) {}

  /// Nguồn có hỗ trợ sắp xếp danh sách theo lượt theo dõi ("Đọc nhiều") không.
  ///
  /// Chỉ MangaDex (REST có param `order[followedCount]`) override về `true`;
  /// nguồn scrape còn lại không ra được danh sách "đọc nhiều" thật sự nên màn
  /// Tìm kiếm sẽ giấu khối này khi nguồn không hỗ trợ.
  bool get supportsSort => false;
}

import 'dart:async';

import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../../services/storage/history_store.dart';

/// Ghi chỗ đang đọc vào lịch sử, gom theo nhịp.
///
/// Cuộn qua vài chục trang là vài chục lượt ghi file nếu ghi ngay mỗi lần đổi
/// trang. Gom lại theo [_every], và [flush] khi đổi chương / rời trình đọc để
/// không mất trang cuối cùng.
class ReaderProgressRecorder {
  ReaderProgressRecorder({
    required this.manga,
    this.sourceId,
    this.totalChapters = 0,
  });

  static const Duration _every = Duration(milliseconds: 600);

  final Manga manga;

  /// Nguồn truyện đang đọc — lưu cùng mục lịch sử để tủ "Tiếp tục đọc" hiện
  /// đúng badge nguồn (mỗi truyện ở hai nguồn là hai mục khác nhau).
  final String? sourceId;

  /// Số chương của truyện lúc mở trình đọc — mốc để lượt soát sau biết nguồn ra
  /// thêm bao nhiêu. Đang đọc tức là đang nhìn thấy danh sách chương, nên mốc
  /// phải nhảy theo, nếu không huy hiệu "chương mới" sẽ đỏ lại ngay lần soát kế.
  final int totalChapters;

  Chapter? _chapter;
  int _chapterIndex = 0;
  int _page = 0;
  int _pageCount = 0;
  bool _pending = false;
  Timer? _timer;

  /// Đổi sang chương khác — chốt chỗ đọc của chương cũ trước đã.
  void useChapter(Chapter chapter, int index) {
    flush();
    _chapter = chapter;
    _chapterIndex = index;
  }

  /// Số trang của chương hiện tại, để kẹp giá trị ghi xuống.
  void usePageCount(int count) => _pageCount = count;

  void record(int page) {
    _page = page;
    _pending = true;
    _timer ??= Timer(_every, flush);
  }

  /// Ghi ngay phần đang treo.
  void flush() {
    _timer?.cancel();
    _timer = null;
    if (!_pending) return;
    _pending = false;
    final chapter = _chapter;
    if (chapter == null || _pageCount <= 0) return;
    HistoryStore.instance.record(
      manga,
      chapter,
      _chapterIndex,
      _page.clamp(0, _pageCount - 1),
      sourceId: sourceId,
      totalChapters: totalChapters,
    );
  }

  void dispose() => flush();
}

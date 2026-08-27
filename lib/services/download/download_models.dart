/// Trạng thái của một chương trong hàng đợi tải.
enum DownloadStatus { queued, downloading, done, error }

/// Một chương đã tải về máy (đủ ảnh), dùng cho "Đọc offline" & "Đóng gói".
class DownloadedChapter {
  final String mangaId;
  final String chapterId;
  final String mangaTitle;
  final String chapterTitle;
  final int pageCount;
  final List<String> pages;

  const DownloadedChapter({
    required this.mangaId,
    required this.chapterId,
    required this.mangaTitle,
    required this.chapterTitle,
    required this.pageCount,
    required this.pages,
  });
}

/// Một chương trong hàng đợi tải.
class DownloadTask {
  final String mangaId;
  final String mangaTitle;
  final String? coverUrl;
  final String chapterId;
  final String chapterTitle;
  final int total;

  /// Referer nguồn chốt lúc enqueue — tải nhớ đúng nguồn dù người dùng đã đổi
  /// nguồn giữa chừng (F5). Null = nguồn không cần header.
  final String? referer;

  DownloadStatus status;
  int progress;
  String? error;

  DownloadTask({
    required this.mangaId,
    required this.mangaTitle,
    this.coverUrl,
    required this.chapterId,
    required this.chapterTitle,
    required this.total,
    this.referer,
    this.status = DownloadStatus.queued,
    this.progress = 0,
    this.error,
  });

  String get key => '$mangaId:$chapterId';
}

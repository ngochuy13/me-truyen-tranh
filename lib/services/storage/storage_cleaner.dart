import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../download/download_manager.dart';
import 'persist.dart';

/// Kết quả một lượt dọn: số thứ đã đụng tới + câu mô tả để UI báo lại.
typedef CleanupOutcome = ({int count, String message});

/// Các thao tác dọn chỗ. Gom vào đây để màn Cài đặt chỉ còn việc gọi và hiển
/// thị — và để test được mà không cần dựng UI.
abstract final class StorageCleaner {
  /// Xoá cache ảnh: RAM (ảnh đã giải mã) **và** đĩa (file `CachedNetworkImage`
  /// tải về). Chỉ xoá RAM là chưa đủ — bìa và trang truyện nằm trên đĩa mới là
  /// phần chiếm chỗ thật.
  static Future<CleanupOutcome> clearImageCache() async {
    final cache = PaintingBinding.instance.imageCache;
    final inMemory = cache.currentSize;
    cache.clear();
    cache.clearLiveImages();
    await DefaultCacheManager().emptyCache();
    return (
      count: inMemory,
      message:
          'Đã xoá cache ảnh ($inMemory ảnh trong bộ nhớ + cache trên đĩa).',
    );
  }

  /// Bỏ khỏi manifest những chương mà file không còn.
  static Future<CleanupOutcome> pruneMissing() async {
    final removed = await DownloadManager.instance.pruneMissing();
    return (
      count: removed,
      message: removed == 0
          ? 'Không có mục hỏng nào.'
          : 'Đã dọn $removed chương không còn file.',
    );
  }

  /// Xoá file CBZ đã xuất.
  ///
  /// Lọc theo đuôi `.cbz` chứ không xoá sạch thư mục: nó nằm trong thư mục
  /// người dùng chọn, vơ đũa cả nắm là xoá nhầm đồ của họ.
  static Future<CleanupOutcome> deleteExports() async {
    final dir = await PersistFile.exportRoot();
    var count = 0;
    await for (final entry in dir.list()) {
      if (entry is! File) continue;
      if (!entry.path.toLowerCase().endsWith('.cbz')) continue;
      await entry.delete();
      count++;
    }
    return (
      count: count,
      message: count == 0
          ? 'Không có file CBZ nào.'
          : 'Đã xoá $count file CBZ.',
    );
  }

  /// Xoá mọi chương đã tải.
  static Future<CleanupOutcome> deleteAllChapters() async {
    final removed = await DownloadManager.instance.deleteAllDownloads();
    return (
      count: removed,
      message: removed == 0
          ? 'Chưa có chương nào để xoá.'
          : 'Đã xoá $removed chương đã tải.',
    );
  }
}

import 'package:flutter/foundation.dart';

/// Referer ảnh của nguồn đang chọn — một số CDN (hinhhinh, truyenvua …) chặn
/// hotlink nên bắt buộc gửi `Referer` đúng nguồn. `MangaApi` cập nhật khi đổi
/// nguồn; các widget ảnh (bìa, reader) đọc ở đây.
class ImageHeaders {
  ImageHeaders._();

  static final ImageHeaders instance = ImageHeaders._();

  /// Referer hiện tại (null = không cần header).
  final ValueNotifier<String?> referer = ValueNotifier<String?>(null);
}

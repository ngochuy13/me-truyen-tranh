import 'package:flutter/foundation.dart';

/// Referer bắt buộc khi tải ảnh — một số CDN (hinhhinh, truyenvua …) chặn
/// hotlink, thiếu header là ảnh 403 trắng màn mà không exception, không log.
///
/// Có **hai lối đọc**, vì app có hai hoàn cảnh khác nhau:
///
/// * [referer] — nguồn đang chọn. Dùng cho trình đọc và hàng đợi tải xuống:
///   ở đó mọi ảnh của một lượt đều thuộc đúng một nguồn.
/// * [refererFor] — tra theo `Manga.sourceId`. Bắt buộc cho trang chủ và tìm
///   kiếm sau khi gom đa nguồn: một màn hình bìa đến từ cả chục nguồn cùng
///   lúc, dùng chung một referer là bìa của mọi nguồn còn lại chết 403.
class ImageHeaders {
  ImageHeaders._();

  static final ImageHeaders instance = ImageHeaders._();

  /// Referer của nguồn đang chọn (null = không cần header).
  final ValueNotifier<String?> referer = ValueNotifier<String?>(null);

  /// Referer đã biết của từng nguồn. `MangaApi` ghi vào đây ngay khi dựng
  /// backend, nên nguồn nào đã trả về truyện thì chắc chắn đã có mặt.
  final Map<String, String?> _bySource = {};

  /// Ghi nhận referer của một nguồn.
  void register(String sourceId, String? value) {
    if (sourceId.isEmpty) return;
    _bySource[sourceId] = value;
  }

  /// Referer dùng cho ảnh thuộc [sourceId].
  ///
  /// Id rỗng (bản của nguồn đang chọn, đường một-nguồn cũ) hoặc nguồn chưa
  /// từng dựng backend thì lùi về [referer] — giữ đúng hành vi trước đây.
  String? refererFor(String? sourceId) {
    if (sourceId == null || sourceId.isEmpty) return referer.value;
    if (!_bySource.containsKey(sourceId)) return referer.value;
    return _bySource[sourceId];
  }

  /// Header sẵn dùng cho ảnh thuộc [sourceId]; `null` khi không cần.
  Map<String, String>? headersFor(String? sourceId) {
    final r = refererFor(sourceId);
    return r == null ? null : {'Referer': r};
  }
}

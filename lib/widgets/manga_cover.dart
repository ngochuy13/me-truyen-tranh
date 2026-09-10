import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../services/source/image_headers.dart';
import '../theme/tokens.dart';

/// Bìa truyện với placeholder + loading + error.
class MangaCover extends StatelessWidget {
  final String? url;

  /// Nguồn mà ảnh này thuộc về (`Manga.sourceId`). Rỗng/`null` = nguồn đang
  /// chọn. Trang chủ gom đa nguồn nên bìa cạnh nhau có thể cần referer khác
  /// nhau — xem [ImageHeaders].
  final String? sourceId;
  final double? width;
  final double? height;
  final double radius;

  const MangaCover({
    super.key,
    this.url,
    this.sourceId,
    this.width,
    this.height,
    this.radius = 8,
  });

  /// Referer theo **nguồn của chính ảnh này** (một số CDN chặn hotlink).
  Map<String, String>? get _headers =>
      ImageHeaders.instance.headersFor(sourceId);

  /// Trần decode ảnh vào RAM theo cỡ hiển thị × devicePixelRatio.
  /// Bìa cỡ lớn (1000px+) thường phóng to gấp nhiều lần so với ô hiển thị;
  /// decode full-size vào RAM cho từng ô lưới lãng phí bộ nhớ. Không áp dụng
  /// cho reader — chỗ đó ảnh được phóng to, cần nguyên cỡ.
  /// `width` có thể là `double.infinity` (ô grid `Expanded`); lúc đó không đặt
  /// trần decode — `Infinity.round()` sẽ ném "Infinity or NaN toInt".
  int? _memCacheWidth(double devicePixelRatio, double w) {
    if (!w.isFinite || w <= 0) return null;
    return (w * devicePixelRatio).round();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final w = width ?? AppControl.coverWidth;
    final h = height ?? AppControl.coverHeight;
    final memCacheWidth = _memCacheWidth(
      MediaQuery.devicePixelRatioOf(context),
      w,
    );
    final placeholder = Container(
      width: w,
      height: h,
      color: p.cardBg,
      alignment: Alignment.center,
      child: Icon(Icons.image_outlined, color: p.textFaint, size: 28),
    );
    if (url == null || url!.isEmpty) {
      return RepaintBoundary(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: placeholder,
        ),
      );
    }
    // RepaintBoundary cô lập repaint của từng bìa với nhau khi lưới cuộn —
    // chỉ bìa vào viewport mới repaint, không vẽ lại cả lưới.
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: CachedNetworkImage(
          imageUrl: url!,
          width: w,
          height: h,
          fit: BoxFit.cover,
          memCacheWidth: memCacheWidth,
          httpHeaders: _headers,
          placeholder: (_, _) => placeholder,
          errorWidget: (_, _, _) => placeholder,
        ),
      ),
    );
  }
}

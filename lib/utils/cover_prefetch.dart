import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

import '../models/manga.dart';
import '../services/source/image_headers.dart';

/// Trần decode ảnh vào RAM theo cỡ hiển thị × devicePixelRatio, chặn cứng
/// 720px. Bìa nguồn thường 1000px+ nhưng ô hiển thị chỉ vài trăm px — decode
/// full-size cho mỗi ô lưới lãng phí bộ nhớ. Giữ cùng cỡ với `MangaCover`
/// render để prefetch bơm đúng thứ render cần, không decode phí RAM.
int decodeWidth(double logicalWidth, double devicePixelRatio) {
  final raw = (logicalWidth * devicePixelRatio).round();
  return raw > 720 ? 720 : raw;
}

/// Bơm `count` bìa đầu danh sách vào Flutter `ImageCache` để khi scroll tới
/// các ô đó hiện ngay, không nháy placeholder. Fire-and-forget: số ảnh tải
/// nền không quan trọng lỗi — mỗi bìa lỗi là chuyện của chính `MangaCover` khi
/// render thật.
///
/// Giữ một `ImageStreamListener` (vô hiệu-callback) sau khi resolve để
/// `ImageInfo` nằm lại trong cache tới khi dùng, thay vì resolve xong listener
/// bị GC kéo ImageInfo đi theo.
void prefetchCovers(List<Manga> covers, {int count = 6}) {
  if (count <= 0 || covers.isEmpty) return;
  final headers = _refererHeaders();
  final end = count >= covers.length ? covers.length : count;
  for (var i = 0; i < end; i++) {
    final url = covers[i].coverUrl;
    if (url == null || url.isEmpty) continue;
    try {
      final provider = CachedNetworkImageProvider(url, headers: headers);
      final stream = provider.resolve(const ImageConfiguration());
      stream.addListener(ImageStreamListener((_, _) {}));
    } catch (_) {
      // Bìa hỏng không được làm đổ luồng prefetch.
    }
  }
}

/// Referer theo nguồn đang chọn — một số CDN chặn hotlink thành 403 nếu thiếu.
Map<String, String>? _refererHeaders() {
  final r = ImageHeaders.instance.referer.value;
  return r == null ? null : {'Referer': r};
}

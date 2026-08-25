import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../services/source/image_headers.dart';

/// Một trang truyện trong dải đọc dọc: **kín chiều ngang**, cao theo tỉ lệ
/// thật của ảnh.
///
/// Khung chờ giữ sẵn chiều cao theo [_slotRatio]. Không giữ chỗ thì mỗi ảnh
/// tải xong lại đẩy dải dịch đi — đang đọc mà trang nhảy là hỏng hẳn trải
/// nghiệm, nhất là khi ảnh phía trên tải chậm hơn ảnh phía dưới.
class ReaderPageImage extends StatelessWidget {
  final String path;
  final bool offline;

  const ReaderPageImage({
    super.key,
    required this.path,
    required this.offline,
  });

  @override
  Widget build(BuildContext context) {
    if (offline) {
      return Image.file(
        File(path),
        width: double.infinity,
        fit: BoxFit.fitWidth,
        errorBuilder: (_, _, _) => const _Slot(child: _Broken()),
        // `wasSynchronouslyLoaded` = ảnh đã có sẵn trong cache: vẽ thẳng, chèn
        // khung chờ vào giữa chỉ tổ nháy một khung hình.
        frameBuilder: (_, child, frame, wasSync) => frame == null && !wasSync
            ? const _Slot(child: _Spinner())
            : child,
      );
    }
    final referer = ImageHeaders.instance.referer.value;
    return CachedNetworkImage(
      imageUrl: path,
      width: double.infinity,
      fit: BoxFit.fitWidth,
      httpHeaders: referer == null ? null : {'Referer': referer},
      placeholder: (_, _) => const _Slot(child: _Spinner()),
      errorWidget: (_, _, _) => const _Slot(child: _Broken()),
    );
  }
}

/// Chỗ giữ sẵn cho một trang chưa tải xong. Tỉ lệ lấy theo trang manga phổ
/// biến (~1.45 lần chiều ngang) — chỉ cần xấp xỉ, ảnh về là tự đúng.
class _Slot extends StatelessWidget {
  final Widget child;
  const _Slot({required this.child});

  static const double _slotRatio = 1.45;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1 / _slotRatio,
      child: ColoredBox(color: Colors.white10, child: Center(child: child)),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 32,
    height: 32,
    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white54),
  );
}

class _Broken extends StatelessWidget {
  const _Broken();

  @override
  Widget build(BuildContext context) => const Icon(
    Icons.broken_image_outlined,
    color: Colors.white38,
    size: 48,
  );
}

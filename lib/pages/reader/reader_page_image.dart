import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../services/reader/reader_display.dart';
import '../../services/source/image_headers.dart';

/// Một trang truyện trong dải đọc dọc: **kín chiều ngang** (mặc định), cao
/// theo tỉ lệ thật của ảnh; hoặc **khớp màn hình** — thu cả trang vào khung
/// nhìn rồi canh giữa.
///
/// Khung chờ giữ sẵn chỗ cho trang chưa tải xong, theo đúng hình dáng trang
/// sau khi tải. Không giữ chỗ thì mỗi ảnh tải xong lại đẩy dải dịch đi — đang
/// đọc mà trang nhảy là hỏng hẳn trải nghiệm, nhất là khi ảnh phía trên tải
/// chậm hơn ảnh phía dưới.
class ReaderPageImage extends StatefulWidget {
  final String path;
  final bool offline;

  /// Cách khớp ảnh vào màn hình.
  final ReaderFit fit;

  /// Chiều cao khung nhìn — bắt buộc khi [fit] = `screen`: dải dọc cho con
  /// chiều cao vô hạn, nên nơi gọi (dải) đo khung nhìn rồi truyền xuống để
  /// trang thu đúng vào màn hình.
  final double viewportHeight;

  const ReaderPageImage({
    super.key,
    required this.path,
    required this.offline,
    this.fit = ReaderFit.width,
    this.viewportHeight = 0,
  });

  @override
  State<ReaderPageImage> createState() => _ReaderPageImageState();
}

class _ReaderPageImageState extends State<ReaderPageImage> {
  /// "Chỉ số thử lại": mỗi lần bấm nút trên trang lỗi thì tăng lên, làm
  /// `CachedNetworkImage` remount (qua `ValueKey`) để tải lại ảnh từ đầu.
  int _retry = 0;

  bool get _screenFit =>
      widget.fit == ReaderFit.screen && widget.viewportHeight > 0;

  @override
  Widget build(BuildContext context) {
    if (widget.offline) return _offline();
    final referer = ImageHeaders.instance.referer.value;
    return CachedNetworkImage(
      key: ValueKey(_retry),
      imageUrl: widget.path,
      width: double.infinity,
      fit: _screenFit ? BoxFit.contain : BoxFit.fitWidth,
      httpHeaders: referer == null ? null : {'Referer': referer},
      placeholder: (_, _) => const _Slot(),
      errorWidget: (_, _, _) =>
          _Slot(child: _Broken(onRetry: () => setState(() => _retry++))),
      // Ảnh về trong chế độ khớp màn hình: ôm đúng khung nhìn rồi căn giữa —
      // thu cả trang vào màn hình thay vì kín ngang.
      imageBuilder: _screenFit
          ? (context, provider) => SizedBox(
              height: widget.viewportHeight,
              width: double.infinity,
              child: Center(
                child: Image(image: provider, fit: BoxFit.contain),
              ),
            )
          : null,
    );
  }

  Widget _offline() {
    return Image.file(
      File(widget.path),
      width: double.infinity,
      fit: _screenFit ? BoxFit.contain : BoxFit.fitWidth,
      errorBuilder: (_, _, _) => const _Slot(child: _Broken()),
      // `wasSynchronouslyLoaded` = ảnh đã có sẵn: vẽ thẳng; chưa thì bọc khung
      // chờ giữ chỗ để dải không nhảy.
      frameBuilder: (_, child, frame, wasSync) => frame == null && !wasSync
          ? const _Slot()
          : _screenFit
          ? SizedBox(
              height: widget.viewportHeight,
              width: double.infinity,
              child: Center(child: child),
            )
          : child,
    );
  }
}

/// Chỗ giữ sẵn cho một trang chưa tải xong. Tỉ lệ lấy theo trang manga phổ
/// biến (~1.45 lần chiều ngang) cho chế độ "theo chiều ngang"; khớp màn hình
/// thì khung chờ là đúng một màn hình.
class _Slot extends StatelessWidget {
  final Widget? child;
  const _Slot({this.child});

  static const double _slotRatio = 1.45;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1 / _slotRatio,
      child: ColoredBox(
        color: Colors.white10,
        child: Center(child: child ?? const _Spinner()),
      ),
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
  final VoidCallback? onRetry;
  const _Broken({this.onRetry});

  @override
  Widget build(BuildContext context) {
    final onRetry = this.onRetry;
    // Trang lỗi có thể là ảnh mạng đang trong thư viện cache dở — chìa nút tải
    // lại thay vì để người đọc bỏ trang vô cứu (U3). Ngoại tuyến không tải ảo
    // được nên không có nút.
    if (onRetry == null) {
      return const Icon(
        Icons.broken_image_outlined,
        color: Colors.white38,
        size: 48,
      );
    }
    return IconButton(
      tooltip: 'Tải lại trang này',
      iconSize: 48,
      color: Colors.white38,
      icon: const Icon(Icons.refresh),
      onPressed: onRetry,
    );
  }
}

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../theme/tokens.dart';

/// Xử lý phím tắt cho trình đọc — dành cho máy bàn / máy tính bảng có bàn
/// phím gắn ngoài, nơi người đọc không bấm bằng ngón được.
///
/// Lấy từ bản novel `me-truyen-chu` (`reader_key_handler.dart`), tinh chỉnh
/// cho dải đọc dọc ảnh manga:
///
/// * `←` / `→` — chương trước / sau. Chỉ nhận `KeyDownEvent`, **không** nhận
///   `KeyRepeatEvent`: giữ phím mà lật liên tục chương là dễ cuốn qua mất một
///   mạch, hết biết mình đang ở đâu.
/// * `↑` / `↓` và `PageUp` / `PageDown` — cuộn dải nửa / gần một màn hình.
///   Ngược với đổi chương, cuộn **có** nhận lặp phím để giữ phím là cuộn trơn.
class ReaderKeyHandler {
  ReaderKeyHandler({
    required ScrollController scroll,
    required VoidCallback onPrevChapter,
    required VoidCallback onNextChapter,
  }) : this._(scroll, onPrevChapter, onNextChapter);

  ReaderKeyHandler._(this._scroll, this._onPrevChapter, this._onNextChapter);

  /// `ScrollController` (không phải `ScrollPosition`) để đọc `.position` **lúc
  /// xử lý phím**, không phải lúc dựng — lúc dựng dải chưa gắn controller vào
  /// ListView nên `.position` chưa tồn tại.
  final ScrollController _scroll;
  final VoidCallback _onPrevChapter;
  final VoidCallback _onNextChapter;

  /// Trả `true` nếu đã nuốt phím (xử lý xong), `false` để đẩy tiếp.
  bool handleKey(KeyEvent event) {
    // Chỉ nhận phím nhấn sơ khởi (`KeyDown`), KHÔNG nhận lặp phím — giữ phím
    // lật liên tục chương là dễ cuốn qua mất một mạch.
    if (event is! KeyDownEvent ||
        !_scroll.hasClients ||
        !_scroll.position.hasContentDimensions) {
      return false;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _onPrevChapter();
      return true;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _onNextChapter();
      return true;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      _scrollBy(-0.5);
      return true;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _scrollBy(0.5);
      return true;
    }
    if (key == LogicalKeyboardKey.pageUp) {
      _scrollBy(-0.9);
      return true;
    }
    if (key == LogicalKeyboardKey.pageDown) {
      _scrollBy(0.9);
      return true;
    }
    return false;
  }

  /// Cuộn theo phần màn hình hiển thị (viewport), âm là lên trên.
  void _scrollBy(double viewports) {
    final position = _scroll.position;
    final target = (position.pixels + position.viewportDimension * viewports)
        .clamp(0.0, position.maxScrollExtent);
    position.animateTo(
      target,
      duration: AppMotion.sheet,
      curve: AppMotion.enter,
    );
  }
}

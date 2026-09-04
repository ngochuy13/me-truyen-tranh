import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../services/reader/reader_display.dart';
import '../../theme/tokens.dart';
import 'reader_page_image.dart';

/// Chế độ lật trang kiểu sách (RTL): mỗi lần một trang trọn màn hình, mở đầu ở
/// trang một, vuốt **phải → trái** để sang trang sau — đọc như truyện tranh
/// Nhật Bản. Trang cuối là khối kết thúc chương (nút sang chương sau).
///
/// Bọc [Directionality] RTL quanh [PageView]: `PageView` đặt trang đầu bên
/// phải, xếp con từ phải sang trái, nên trang cuối + khối kết thúc nằm bên trái
/// hết — vuốt trái là tới trang sau, đúng chiều đọc. `onPageChanged` vẫn trả
/// chỉ số tuyến tính của chương qua `PageView` đã tự phân giải hướng.
class ReaderPagedView extends StatefulWidget {
  final List<String> pages;
  final bool offline;

  /// Trang mở đầu (khôi phục từ lịch sử). 0 = đọc từ đầu chương.
  final int initialPage;

  final ValueChanged<int> onPageChanged;
  final VoidCallback onTap;

  /// Chuyển chương bằng phím `←`/`→` ở mép trang (máy bàn) — `null` nghĩa đầu
  /// kia không có chương.
  final VoidCallback? onPrevChapter;
  final VoidCallback? onNextChapter;

  /// Khối cuối chương — hiện ở trang sau cùng.
  final Widget footer;

  /// Cách khớp ảnh vào màn hình, từ tuỳ chọn hiển thị.
  final ReaderFit fit;

  const ReaderPagedView({
    super.key,
    required this.pages,
    required this.offline,
    required this.initialPage,
    required this.onPageChanged,
    required this.onTap,
    required this.footer,
    this.onPrevChapter,
    this.onNextChapter,
    this.fit = ReaderFit.width,
  });

  @override
  State<ReaderPagedView> createState() => _ReaderPagedViewState();
}

class _ReaderPagedViewState extends State<ReaderPagedView> {
  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: widget.initialPage);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // LayoutBuilder để truyền chiều cao khung nhìn xuống ảnh (cần cho
    // ReaderFit.screen — thu cả trang vào màn hình).
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportHeight = constraints.maxHeight;
        final list = PageView.builder(
          controller: _controller,
          onPageChanged: widget.onPageChanged,
          itemCount: widget.pages.length + 1,
          itemBuilder: (context, i) {
            if (i == widget.pages.length) return widget.footer;
            return SizedBox(
              width: double.infinity,
              height: double.infinity,
              child: Center(
                child: ReaderPageImage(
                  path: widget.pages[i],
                  offline: widget.offline,
                  fit: widget.fit,
                  viewportHeight: viewportHeight,
                ),
              ),
            );
          },
        );
        final rtl = Directionality(
          textDirection: TextDirection.rtl,
          child: list,
        );
        final gesture = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: rtl,
        );
        // Phím `←`/`→` lật trang (máy bàn). Trong RTL, `arrowRight` đi sang
        // trang *trước* (về phải), `arrowLeft` sang trang *sau* (về trái).
        final hasBoundary =
            widget.onPrevChapter != null || widget.onNextChapter != null;
        if (!hasBoundary) return gesture;
        return Focus(
          autofocus: true,
          onKeyEvent: (node, event) {
            if (event is! KeyDownEvent) return KeyEventResult.ignored;
            final key = event.logicalKey;
            if (key == LogicalKeyboardKey.arrowLeft) {
              _flip(1);
              return KeyEventResult.handled;
            }
            if (key == LogicalKeyboardKey.arrowRight) {
              _flip(-1);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: gesture,
        );
      },
    );
  }

  /// Lật trang theo hướng đọc: `+1` sang sau (RTL = về trái), `-1` về trước.
  /// Chạm mép ngoài (trang đầu/chương trước, trang cuối/chương sau) thì nhường
  /// cho nút đổi chương.
  void _flip(int delta) {
    if (!_controller.hasClients) return;
    final target = _controller.page?.round() ?? widget.initialPage;
    final next = target + delta;
    if (next < 0) {
      widget.onPrevChapter?.call();
      return;
    }
    if (next > widget.pages.length) {
      widget.onNextChapter?.call();
      return;
    }
    _controller.animateToPage(
      next.clamp(0, widget.pages.length),
      duration: AppMotion.sheet,
      curve: AppMotion.enter,
    );
  }
}

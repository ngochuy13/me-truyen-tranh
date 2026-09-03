import 'package:flutter/widgets.dart';

/// Ngưỡng bố cục theo bề rộng màn hình.
enum FormFactor { compact, medium, expanded }

class Breakpoints {
  Breakpoints._();

  static const double medium = 720;
  static const double expanded = 1080;

  static FormFactor of(BuildContext context) =>
      fromWidth(MediaQuery.sizeOf(context).width);

  static FormFactor fromWidth(double w) {
    if (w >= expanded) return FormFactor.expanded;
    if (w >= medium) return FormFactor.medium;
    return FormFactor.compact;
  }

  /// Có dùng bố cục desktop (điều hướng bên, nhiều cột) hay không.
  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= medium;

  /// Số cột lưới **bìa truyện**.
  ///
  /// Khác [storyColumns] ở đúng một chỗ quan trọng: điện thoại vẫn là **2 cột**.
  /// Bìa là nội dung của một app truyện tranh — mỗi hàng một truyện biến màn
  /// dọc thành danh sách chữ và bắt cuộn gấp đôi để xem cùng số truyện. Chỉ khi
  /// hẹp dưới 380 (cửa sổ chia đôi, màn ngoài máy gập) mới rơi về một cột.
  static int coverColumns(double width) {
    if (width >= 1500) return 6;
    if (width >= 1200) return 5;
    if (width >= 900) return 4;
    if (width >= medium) return 3;
    if (width >= 380) return 2;
    return 1;
  }

  /// Tỉ lệ ô lưới bìa theo số cột.
  ///
  /// Ô càng hẹp thì phần chữ dưới bìa càng chiếm **tỉ lệ** lớn hơn của ô, nên ô
  /// phải cao hơn tương đối. Dùng 0.58 của desktop cho lưới 2 cột trên điện
  /// thoại là chữ chạm đáy thẻ.
  static double coverAspectRatio(int columns) => columns <= 2 ? 0.52 : 0.58;

  /// Số cột lưới truyện gợi ý theo bề rộng.
  static int storyColumns(double width) {
    if (width >= 1500) return 5;
    if (width >= 1200) return 4;
    if (width >= 900) return 3;
    if (width >= medium) return 2;
    return 1;
  }
}

/// Giới hạn bề rộng nội dung và canh giữa.
///
/// Trên màn 27" một cột chữ trải hết bề ngang thì mắt phải quét cả gang tay cho
/// mỗi dòng. Bọc nội dung dạng cột (chi tiết, cài đặt, form) bằng widget này;
/// lưới bìa thì tăng số cột thay vì kéo dãn ô.
class ContentWidth extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const ContentWidth({super.key, required this.child, this.maxWidth = 1200});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

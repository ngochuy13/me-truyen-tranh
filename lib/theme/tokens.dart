import 'package:flutter/material.dart';

/// Design tokens — mọi bề mặt/độ nổi/kích thước control lấy ở đây.
/// Không gõ lại hex hay số magic trong widget.
///
/// Đồng bộ với hệ "Grid calm" của `me-truyen-chu`: bảng màu và thang bo góc
/// giống hệt để hai app đọc như một bộ. Cách dùng: `context.palette`,
/// `context.surface`, `context.card` (extension cuối file)
/// thay vì tự dựng `AppPalette(Theme.of(context)...)`.

/// Bảng màu nền tảng. Light = giấy trắng ấm + mực gần đen; Dark = than chì sâu
/// + mực trắng ngà.
class AppPalette {
  final Brightness brightness;
  const AppPalette(this.brightness);

  bool get isDark => brightness == Brightness.dark;
  Color _p(Color light, Color dark) => isDark ? dark : light;

  Color get windowBg => _p(const Color(0xFFFFFFFF), const Color(0xFF0A0A0A));
  Color get panelBg => _p(const Color(0xFFF9F9F8), const Color(0xFF141414));
  Color get cardBg => _p(const Color(0xFFF3F3F2), const Color(0xFF1E1E1E));
  Color get cardBgHover => _p(const Color(0xFFECECEA), const Color(0xFF252525));
  Color get divider => _p(const Color(0x14000000), const Color(0x1FFFFFFF));

  /// Fill của action chính — **chữ trắng nằm trên nó**, nên cố định cả 2 theme.
  Color get accent => const Color(0xFF2F5BEA);

  /// Accent làm *dấu* trên bề mặt (icon, chữ). Ở dark phải sáng hơn [accent] để
  /// đạt 3:1 (WCAG 1.4.11) — **đừng gộp hai token này**: sáng [accent] lên sẽ
  /// tụt chữ trắng của nút xuống dưới ngưỡng.
  Color get accentOnSurface =>
      _p(const Color(0xFF2F5BEA), const Color(0xFF6E8BFF));
  Color get accentWash => _p(const Color(0xFFE7ECFD), const Color(0xFF1B2540));

  /// Accent trầm hơn cho nền/đường viền phụ — dùng khi [accent] quá chói cạnh
  /// nội dung (viền pill đang chọn, gạch chân tab).
  Color get accentMuted => _p(const Color(0xFF3550C8), const Color(0xFF4E6BF0));

  Color get online => _p(const Color(0xFF15803D), const Color(0xFF3FB950));
  Color get warn => _p(const Color(0xFFB45309), const Color(0xFFFFB020));

  Color get textPrimary => _p(const Color(0xFF1A1A18), const Color(0xFFF5F5F5));
  Color get textSecondary =>
      _p(const Color(0xFF62615B), const Color(0xFFA8A8A2));
  Color get textFaint => _p(const Color(0xFF8E8D86), const Color(0xFF6E6E68));
}

/// Lớp chrome: overlay trạng thái trên bề mặt.
///
/// Overlay đen (trên nền sáng) ↔ trắng (trên nền tối) để trạng thái thấy được ở
/// cả hai theme.
class AppSurface {
  final Brightness brightness;
  const AppSurface(this.brightness);

  bool get _d => brightness == Brightness.dark;
  Color _p(Color light, Color dark) => _d ? dark : light;

  Color get selectedFill =>
      _p(const Color(0x0D000000), const Color(0x14FFFFFF));

  /// Hover phải nhạt hơn [selectedFill] — đậm lên là trông như đang được chọn.
  Color get hoverFill => _p(const Color(0x07000000), const Color(0x0DFFFFFF));

  Color get accentWash => _p(const Color(0x142F5BEA), const Color(0x242F5BEA));
  Color get accentWashHover =>
      _p(const Color(0x1F2F5BEA), const Color(0x332F5BEA));

  /// Giếng lõm trong panel (cột danh sách).
  Color get recess => _p(const Color(0x08000000), const Color(0x0FFFFFFF));

  /// Lift mềm cho bề mặt nổi — độ sâu đến từ hairline + shadow, không từ viền.
  List<BoxShadow> get shadow => _d
      ? const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ];
}

/// Chrome mờ: pill, menu, thanh công cụ.
class AppGlass {
  final Brightness brightness;
  const AppGlass(this.brightness);

  bool get _d => brightness == Brightness.dark;
  Color _p(Color light, Color dark) => _d ? dark : light;

  Color get surfaceFill => _p(const Color(0xFFFFFFFF), const Color(0xFF202020));
  Color get surfaceHoverFill =>
      _p(const Color(0xFFF7F7F6), const Color(0xFF272727));

  /// Rim hairline quanh bề mặt kính.
  Color get hair => _p(const Color(0x14000000), const Color(0x1FFFFFFF));

  /// Rim rõ hơn cho bề mặt cần nổi hẳn.
  Color get lift => _p(const Color(0x2E000000), const Color(0x2EFFFFFF));

  List<BoxShadow> get cardShadow => _d
      ? const [
          BoxShadow(
            color: Color(0x59000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ];
}

/// Bề mặt card nội dung — fill + shadow theo trạng thái nghỉ/hover.
class AppCard {
  final Brightness brightness;
  const AppCard(this.brightness);

  bool get _d => brightness == Brightness.dark;
  Color _p(Color light, Color dark) => _d ? dark : light;

  static const double radius = 12;
  static const double insetRadius = 8;

  Color get base => _p(const Color(0xFFFFFFFF), const Color(0xFF1E1E1E));

  /// Tô accent rất nhạt cho card đang chọn / đang phát.
  Color get tint10 => const Color(0x1A2F5BEA);
  Color get tint18 => const Color(0x2E2F5BEA);

  /// Tile lõm bên trong một card.
  Color get inset => _p(const Color(0xFFF7F7F5), const Color(0xFF181818));

  List<BoxShadow> get shadow => _d
      ? const [
          BoxShadow(
            color: Color(0x4D000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ];

  /// Card tiêu điểm — mạnh hơn + quầng accent. Mỗi màn hình chỉ **một** cái.
  List<BoxShadow> get heroShadow => _d
      ? const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
          BoxShadow(
            color: Color(0x332F5BEA),
            blurRadius: 28,
            offset: Offset(0, 6),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 22,
            offset: Offset(0, 9),
          ),
          BoxShadow(
            color: Color(0x1F2F5BEA),
            blurRadius: 26,
            offset: Offset(0, 6),
          ),
        ];
}

/// Màu thương hiệu — **cố định cả hai theme**: logo phải nhận ra được như nhau
/// ở sáng lẫn tối, và phải khớp icon trên Dock (`tool/make_app_icon.py` đọc
/// đúng ba màu này).
abstract final class AppBrand {
  static const List<Color> colors = [
    Color(0xFF5C7CF0),
    Color(0xFF2F5BEA),
    Color(0xFF3550C8),
  ];

  static const LinearGradient gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: colors,
  );

  /// Glyph của logo — cùng codepoint với icon launcher.
  static const IconData mark = Icons.collections_bookmark_rounded;
}

/// Chuyển động: liền mạch chứ không trang trí. Dài tới mức *nhận ra là
/// animation* thì đã quá dài cho một hover.
abstract final class AppMotion {
  static const Duration hover = Duration(milliseconds: 130);

  /// Đổi nội dung tại chỗ (skeleton -> dữ liệu, đổi tab).
  static const Duration swap = Duration(milliseconds: 160);

  /// Sheet, expand/collapse, `AnimatedSwitcher` đổi nội dung.
  static const Duration sheet = Duration(milliseconds: 220);

  /// Chuyển trang / reset danh sách.
  static const Duration page = Duration(milliseconds: 300);

  /// Ảnh/hero fade-in.
  static const Duration fade = Duration(milliseconds: 200);

  /// Nhấp nháy tuần hoàn (skeleton / shimmer) — ngoại lệ `Curves.linear`; cấm
  /// dùng cho UI chức năng.
  static const Duration pulse = Duration(milliseconds: 1100);

  static const Curve curve = Curves.easeOut;

  /// Vào cảnh: decelerate (đi vào nhanh, chậm lại lúc dừng) — chuẩn cho
  /// sheet/detail/page mở ra.
  static const Curve enter = Curves.easeOutCubic;

  /// Ra cảnh: accelerate uyển chuyển cho UI bị thu hồi (đóng sheet, ẩn panel).
  static const Curve exit = Curves.easeIn;
}

/// Không gian (khoảng cách) thống nhất.
///
/// ⚠️ Thang này **mịn hơn** bản `me-truyen-chu` (4/8/16/24): truyện tranh xếp
/// lưới bìa dày nên cần thêm nấc 12 và 32. Hệ quả: `AppSpace.normal` ở đây là
/// 12 chứ không phải 8 như bên kia — khi bê widget từ app khác sang thì kiểm
/// lại khoảng cách thay vì tin tên token.
abstract final class AppSpace {
  static const double xs = 4;
  static const double tight = 8;
  static const double normal = 12;
  static const double loose = 16;
  static const double section = 24;
  static const double page = 32;
}

/// Kích thước control & text — một bộ số cho mọi control, đổi ở đây chứ không
/// đổi ở call site.
abstract final class AppControl {
  /// Bo góc control (nút, ô nhập, hover row) — thang macOS như `me-truyen-chu`.
  static const double radius = 8;

  /// Bo góc bề mặt card nội dung. Tách khỏi [radius]: card to hơn control nên
  /// bo lớn hơn, gộp lại sẽ làm nút trông tròn quá / card trông cứng quá.
  static const double cardRadius = AppCard.radius;

  static const double pillRadius = 11;
  static const double menuRadius = 6;

  /// ⚠️ Lệch guide desktop có chủ đích: app build cả Android/iOS nên nút
  /// full-width giữ 44 cho vừa ngón tay (Apple HIG tối thiểu 44).
  static const double primaryButtonHeight = 44;

  /// Chiều cao control chuẩn (macOS).
  static const double height = 32;

  /// Pill/chip trên thanh lọc. **Cả thanh phải cùng số này** để đọc như một dải.
  static const double pillHeight = 34;

  /// Ô nhập: cao hơn nút vì để *gõ*, không phải để *bấm*.
  static const double fieldHeight = 36;

  static const double fontSize = 13;
  static const double pillFontSize = 13.5;
  static const FontWeight fontWeight = FontWeight.w600;

  static const double iconSize = 16;
  static const double iconSizeChip = 13;

  static const EdgeInsets padding = EdgeInsets.symmetric(horizontal: 14);
  static const EdgeInsets paddingSmall = EdgeInsets.symmetric(horizontal: 10);

  static const double coverWidth = 112;
  static const double coverHeight = 156;
}

/// Lối tắt đọc token từ `context` — khỏi lặp `AppPalette(Theme.of(...))`.
extension AppTokens on BuildContext {
  Brightness get _b => Theme.of(this).brightness;

  AppPalette get palette => AppPalette(_b);
  AppSurface get surface => AppSurface(_b);
  AppGlass get glass => AppGlass(_b);
  AppCard get card => AppCard(_b);
}

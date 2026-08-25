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

  /// Hover phải nhạt — đậm lên là trông như đang được chọn.
  Color get hoverFill => _d ? const Color(0x0DFFFFFF) : const Color(0x07000000);
}

/// Bề mặt card nội dung — fill + shadow theo trạng thái nghỉ/hover.
class AppCard {
  final Brightness brightness;
  const AppCard(this.brightness);

  bool get _d => brightness == Brightness.dark;
  Color _p(Color light, Color dark) => _d ? dark : light;

  static const double radius = 12;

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
  static const Curve curve = Curves.easeOut;
}

/// Không gian (khoảng cách) thống nhất.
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

  static const double pillFontSize = 13.5;
  static const FontWeight fontWeight = FontWeight.w600;

  static const EdgeInsets paddingSmall = EdgeInsets.symmetric(horizontal: 10);

  static const double coverWidth = 112;
  static const double coverHeight = 156;
}

/// Lối tắt đọc token từ `context` — khỏi lặp `AppPalette(Theme.of(...))`.
extension AppTokens on BuildContext {
  Brightness get _b => Theme.of(this).brightness;

  AppPalette get palette => AppPalette(_b);
  AppSurface get surface => AppSurface(_b);
  AppCard get card => AppCard(_b);
}

import 'package:flutter/material.dart';

/// Design tokens — mọi bề mặt/độ nổi/kích thước control lấy ở đây.
/// Không gõ lại hex hay số magic trong widget.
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

  Color get accent => const Color(0xFF2F5BEA);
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

class AppSurface {
  final Brightness brightness;
  const AppSurface(this.brightness);

  bool get _d => brightness == Brightness.dark;
  Color _p(Color light, Color dark) => _d ? dark : light;

  Color get selectedFill =>
      _p(const Color(0x0D000000), const Color(0x14FFFFFF));
  Color get hoverFill => _p(const Color(0x07000000), const Color(0x0DFFFFFF));
  Color get accentWash => _p(const Color(0x142F5BEA), const Color(0x242F5BEA));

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

/// Không gian (khoảng cách) thống nhất.
abstract final class AppSpace {
  static const double xs = 4;
  static const double tight = 8;
  static const double normal = 12;
  static const double loose = 16;
  static const double section = 24;
  static const double page = 32;
}

/// Kích thước control & text.
abstract final class AppControl {
  static const double radius = 12;
  static const double menuRadius = 14;
  static const double iconSize = 18;
  static const double sphereSize = 34;
  static const double primaryButtonHeight = 44;
  static const double finger = 160;
  static const double coverWidth = 112;
  static const double coverHeight = 156;
  static const double heroCoverHeight = 320;
}

extension PaletteX on BuildContext {
  AppPalette get palette => AppPalette(Theme.of(this).brightness);
  AppSurface get surface => AppSurface(Theme.of(this).brightness);
  Color get accent => palette.accent;
}

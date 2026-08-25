import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'tokens.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final p = AppPalette(brightness);
    final scheme = ColorScheme.fromSeed(
      seedColor: p.accent,
      brightness: brightness,
      surface: p.windowBg,
    );
    final base = ThemeData(brightness: brightness, colorScheme: scheme);
    final text = _textTheme(base.textTheme, p);

    return base.copyWith(
      scaffoldBackgroundColor: p.windowBg,
      colorScheme: scheme.copyWith(
        primary: p.accent,
        onPrimary: Colors.white,
        secondary: p.accentOnSurface,
        surface: p.windowBg,
        surfaceContainerHighest: p.cardBg,
        onSurface: p.textPrimary,
        outline: p.divider,
      ),
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: p.panelBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: p.textPrimary),
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: p.cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppControl.radius),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.cardBg,
        selectedColor: p.accent,
        labelStyle: text.labelMedium?.copyWith(color: p.textSecondary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(color: p.divider),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.divider, space: 1, thickness: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(AppControl.primaryButtonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppControl.radius),
          ),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppControl.primaryButtonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppControl.radius),
          ),
          side: BorderSide(color: p.divider),
          textStyle: text.labelLarge,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.windowBg,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppControl.menuRadius),
          side: BorderSide(color: p.divider),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.panelBg,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.accentWash,
        elevation: 0,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: p.panelBg,
        indicatorColor: p.accentWash,
        selectedIconTheme: IconThemeData(color: p.accentOnSurface),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.accent),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.cardBg,
        hintStyle: text.bodyMedium?.copyWith(color: p.textFaint),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base, AppPalette p) {
    TextStyle h(double size) => TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
        );
    TextStyle b(double size, {Color? color}) => TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w400,
          color: color ?? p.textPrimary,
        );
    return base
        .copyWith(
          headlineSmall: h(25),
          titleLarge: h(22),
          titleMedium: h(17),
          titleSmall: h(15),
          bodyLarge: b(16.5),
          bodyMedium: b(15),
          bodySmall: b(13.5, color: p.textSecondary),
          labelLarge: h(14.5),
          labelMedium: h(13),
          labelSmall: h(12),
        )
        .apply(bodyColor: p.textPrimary, displayColor: p.textPrimary);
  }
}

/// ScrollBehaviour cho phép kéo bằng chuột & trackpad (desktop).
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

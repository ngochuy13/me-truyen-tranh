import 'package:flutter/material.dart';

/// Nơi giữ theme (sáng/tối) toàn cục.
class ThemeStore {
  ThemeStore._();
  static final ThemeStore instance = ThemeStore._();

  final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.dark);
}

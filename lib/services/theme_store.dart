import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Nơi giữ theme (sáng/tối/theo hệ thống) toàn cục, có nhớ lựa chọn.
///
/// Trước đây chỉ là ValueNotifier trong RAM: bật tối xong mở lại app là mất.
class ThemeStore {
  ThemeStore._();
  static final ThemeStore instance = ThemeStore._();

  static const String _key = 'theme_mode';

  final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.system);

  /// Đọc lựa chọn đã lưu. Gọi một lần lúc bootstrap.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    mode.value = _parse(prefs.getString(_key));
  }

  /// Đổi theme và ghi nhớ.
  Future<void> setMode(ThemeMode value) async {
    if (mode.value == value) return;
    mode.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, value.name);
  }

  static ThemeMode _parse(String? raw) => switch (raw) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
}

import 'package:flutter/material.dart';

import '../../services/theme_store.dart';
import '../../theme/tokens.dart';
import 'setting_tile.dart';

/// Chọn giao diện sáng / tối / theo hệ thống.
class ThemeModeField extends StatelessWidget {
  const ThemeModeField({super.key});

  static String label(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'Sáng',
    ThemeMode.dark => 'Tối',
    ThemeMode.system => 'Theo hệ thống',
  };

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeStore.instance.mode,
      builder: (context, mode, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingTile(
            icon: Icons.dark_mode_outlined,
            title: 'Giao diện',
            subtitle: label(mode),
          ),
          // Ba lựa chọn xuống hàng riêng: nhét vào `trailing` của ListTile là
          // tràn ngang trên màn hẹp.
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.normal),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('Hệ thống'),
                  ),
                  ButtonSegment(value: ThemeMode.light, label: Text('Sáng')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Tối')),
                ],
                selected: {mode},
                onSelectionChanged: (sel) =>
                    ThemeStore.instance.setMode(sel.first),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Một dòng thông tin trong màn Cài đặt: icon + nhãn + giá trị.
class SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const SettingTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: p.accentOnSurface),
      title: Text(title, style: theme.textTheme.titleSmall),
      subtitle: Text(subtitle, style: theme.textTheme.bodySmall),
    );
  }
}

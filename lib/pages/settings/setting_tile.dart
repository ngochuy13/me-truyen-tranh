import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Một dòng thông tin trong màn Cài đặt: icon + nhãn + giá trị.
class SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  /// Nút bên phải (làm mới, thử lại…). Dòng chỉ đọc mà hỏng thì không có nút
  /// nào để chữa — người dùng chỉ còn cách khởi động lại app.
  final Widget? trailing;

  /// Màu chữ phụ — dùng khi giá trị là một lỗi, không phải một con số.
  final Color? subtitleColor;

  const SettingTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    // Gộp nhãn + giá trị: đọc riêng "Dung lượng đã dùng" rồi "1.2 GB" ở hai
    // node khác nhau là bắt người nghe tự ghép.
    return Semantics(
      label: title,
      value: subtitle,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: p.accentOnSurface),
        title: Text(title, style: theme.textTheme.titleSmall),
        subtitle: Text(
          subtitle,
          style: theme.textTheme.bodySmall?.copyWith(color: subtitleColor),
        ),
        trailing: trailing,
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Tiêu đề một mục + hành động bên phải.
///
/// Mọi mục trên trang phải mở đầu giống nhau: cùng cỡ chữ, cùng lề, hành động
/// luôn ở mép phải. Tự viết `Row(Text(...), Spacer(), TextButton(...))` ở từng
/// chỗ chính là cách các mục lệch nhau vài pixel.
class SectionHeader extends StatelessWidget {
  final String title;

  /// Câu phụ dưới tiêu đề (vd: "cập nhật 5 phút trước").
  final String? subtitle;

  /// Chữ tĩnh bên phải khi mục không có hành động (vd: "12/40").
  final String? trailingText;

  /// Có [onSeeAll] thì hiện nút chữ bên phải.
  final VoidCallback? onSeeAll;

  /// Chữ trên nút — không phải mục nào cũng là "Xem thêm" (vd: "Xoá" cho lịch
  /// sử tìm kiếm).
  final String seeAllLabel;

  final EdgeInsets padding;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailingText,
    this.onSeeAll,
    this.seeAllLabel = 'Xem thêm',
    this.padding = const EdgeInsets.only(bottom: AppSpace.normal),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textFaint,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (trailingText != null)
            Text(
              trailingText!,
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.textFaint,
              ),
            ),
          if (onSeeAll != null)
            TextButton(onPressed: onSeeAll, child: Text(seeAllLabel)),
        ],
      ),
    );
  }
}

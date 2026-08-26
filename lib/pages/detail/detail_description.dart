import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Mô tả truyện với nút "Xem thêm / Thu gọn".
class DetailDescription extends StatelessWidget {
  final String text;
  final bool expanded;
  final VoidCallback onToggle;
  const DetailDescription({
    super.key,
    required this.text,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (text.isEmpty) return const SizedBox.shrink();
    final maxLines = expanded ? null : 4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          maxLines: maxLines,
          overflow: maxLines == null ? null : TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpace.xs),
        TextButton(
          onPressed: onToggle,
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(expanded ? 'Thu gọn' : 'Xem thêm'),
        ),
      ],
    );
  }
}

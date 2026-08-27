import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Nút menu lọc dạng chip: mở [PopupMenuButton], hiện check bên cạnh mục chọn.
class FilterMenu extends StatelessWidget {
  final IconData icon;
  final String label;
  final ValueChanged<Object?> onSelected;
  final List<PopupMenuEntry<Object?>> items;

  const FilterMenu({
    super.key,
    required this.icon,
    required this.label,
    required this.onSelected,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return PopupMenuButton<Object?>(
      onSelected: onSelected,
      itemBuilder: (_) => items,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: p.cardBg,
          borderRadius: BorderRadius.circular(AppControl.pillRadius),
          border: Border.all(color: p.divider),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: p.textSecondary),
            const SizedBox(width: 6),
            Text(label, style: theme.textTheme.labelMedium),
            Icon(Icons.arrow_drop_down, size: 18, color: p.textFaint),
          ],
        ),
      ),
    );
  }
}

/// Một dòng trong menu bộ lọc: icon check thay đổi theo trạng thái chọn.
class FilterMenuRow extends StatelessWidget {
  final String label;
  final bool selected;

  const FilterMenuRow({super.key, required this.label, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(selected ? Icons.check : Icons.radio_button_unchecked, size: 16),
        const SizedBox(width: 8),
        Text(label),
      ],
    );
  }
}

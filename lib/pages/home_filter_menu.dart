import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Nút mở menu lọc, mang **đúng dáng pill** của `PillChoice`.
///
/// Trước đây menu tự dựng Container riêng (cao 6+6+chữ ≈ 29) đứng cạnh
/// `SegmentedButton` cao 40 — hàng lọc so le như xếp gạch hỏng. Giờ mọi thứ
/// trên thanh lọc đều cao [AppControl.pillHeight]; khác biệt duy nhất là menu
/// có mũi tên xuống.
class FilterMenu extends StatelessWidget {
  final IconData icon;
  final String label;
  final ValueChanged<Object?> onSelected;
  final List<PopupMenuEntry<Object?>> items;

  /// Bộ lọc đang khác mặc định — tô như pill đang chọn để nhìn thanh lọc là
  /// biết ngay đang lọc cái gì.
  final bool active;

  const FilterMenu({
    super.key,
    required this.icon,
    required this.label,
    required this.onSelected,
    required this.items,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final glass = context.glass;
    final fg = active ? Colors.white : palette.textSecondary;

    return Semantics(
      button: true,
      label: '$label, mở danh sách chọn',
      excludeSemantics: true,
      child: PopupMenuButton<Object?>(
        onSelected: onSelected,
        itemBuilder: (_) => items,
        tooltip: '',
        position: PopupMenuPosition.under,
        child: Container(
          height: AppControl.pillHeight,
          padding: AppControl.paddingSmall,
          decoration: BoxDecoration(
            color: active ? palette.accent : glass.surfaceFill,
            borderRadius: BorderRadius.circular(AppControl.pillRadius),
            border: Border.all(color: active ? palette.accent : glass.hair),
            boxShadow: active ? glass.cardShadow : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: AppControl.iconSizeChip, color: fg),
              const SizedBox(width: 6),
              // Nhãn nguồn/ngôn ngữ có thể dài — cắt thay vì đẩy tràn hàng.
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: AppControl.pillFontSize,
                    fontWeight: AppControl.fontWeight,
                  ),
                ),
              ),
              Icon(
                Icons.expand_more_rounded,
                size: AppControl.iconSizeChip + 3,
                color: fg,
              ),
            ],
          ),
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
    final p = context.palette;
    return Row(
      children: [
        Icon(
          selected ? Icons.check : Icons.radio_button_unchecked,
          size: 16,
          color: selected ? p.accentOnSurface : p.textFaint,
        ),
        const SizedBox(width: AppSpace.tight),
        Text(
          label,
          style: TextStyle(
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

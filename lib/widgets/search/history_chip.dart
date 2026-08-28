import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Pill của một từ khoá trong lịch sử tìm: icon đồng hồ + nhãn, kèm nút xoá
/// riêng. Bấm thân pill = tìm lại từ khoá, bấm × = gỡ khỏi lịch sử.
class HistoryChip extends StatelessWidget {
  final String keyword;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const HistoryChip({
    super.key,
    required this.keyword,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Material(
      color: p.accentWash,
      borderRadius: BorderRadius.circular(AppControl.pillRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppControl.pillRadius),
        child: Padding(
          padding: const EdgeInsets.only(
            left: AppSpace.normal,
            right: AppSpace.xs,
            top: 6,
            bottom: 6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.history,
                size: 16,
                color: p.textSecondary,
              ),
              const SizedBox(width: AppSpace.tight),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(
                  keyword,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.close, size: 15),
                color: p.textSecondary,
                visualDensity: VisualDensity.compact,
                tooltip: 'Xoá khỏi lịch sử',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 24,
                  minHeight: 24,
                ),
                iconSize: 15,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

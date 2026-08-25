import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Một hành động dọn dẹp: nhãn, mô tả, và có phải hành động phá huỷ không.
typedef CleanupAction = ({
  IconData icon,
  String label,
  String hint,
  bool destructive,
  Future<void> Function() run,
});

/// Khối "Dọn dẹp" trong Cài đặt: giải phóng RAM/đĩa và gỡ mục hỏng.
class CleanupSection extends StatelessWidget {
  final List<CleanupAction> actions;

  /// Nhãn của hành động đang chạy (null = rảnh) — khoá nút để không bấm chồng.
  final String? running;

  const CleanupSection({
    super.key,
    required this.actions,
    required this.running,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final busy = running != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.cleaning_services_outlined, color: p.accentOnSurface),
            const SizedBox(width: AppSpace.loose),
            Text('Dọn dẹp', style: theme.textTheme.titleSmall),
          ],
        ),
        const SizedBox(height: AppSpace.tight),
        for (final action in actions) ...[
          _ActionRow(
            action: action,
            enabled: !busy,
            busy: running == action.label,
          ),
          const SizedBox(height: AppSpace.tight),
        ],
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  final CleanupAction action;
  final bool enabled;
  final bool busy;

  const _ActionRow({
    required this.action,
    required this.enabled,
    required this.busy,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpace.xs),
            child: Text(
              action.hint,
              style: theme.textTheme.bodySmall?.copyWith(color: p.textFaint),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.normal),
        // Nút giữ bề ngang cố định để cả cột thẳng hàng, và không nhảy cỡ khi
        // đổi sang spinner.
        SizedBox(
          width: 190,
          child: OutlinedButton.icon(
            onPressed: enabled ? action.run : null,
            style: OutlinedButton.styleFrom(
              foregroundColor: action.destructive ? p.warn : null,
              side: BorderSide(color: action.destructive ? p.warn : p.divider),
            ),
            icon: busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(action.icon, size: 18),
            label: Text(action.label),
          ),
        ),
      ],
    );
  }
}

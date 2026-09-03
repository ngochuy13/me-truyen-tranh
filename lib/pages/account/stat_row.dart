import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Một dòng thông số trong card hồ sơ tài khoản: nhãn trái, giá trị phải.
class StatRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool last;

  const StatRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.normal + 2,
            vertical: AppSpace.normal,
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: palette.textFaint),
              const SizedBox(width: AppSpace.normal + 2),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ),
              Text(value, style: theme.textTheme.titleSmall),
            ],
          ),
        ),
        if (!last) const Divider(height: 1, indent: 14, endIndent: 14),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Trạng thái rỗng: icon + tiêu đề + mô tả + lối ra.
class EmptyView extends StatelessWidget {
  final String message;
  final String? hint;
  final IconData icon;
  final Widget? action;

  const EmptyView({
    super.key,
    required this.message,
    this.hint,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  const EmptyView.noMatches({super.key, this.hint})
    : message = 'Không có truyện nào khớp bộ lọc.',
      icon = Icons.filter_alt_off_outlined,
      action = null;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.section),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: p.textFaint),
            const SizedBox(height: AppSpace.loose),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall,
            ),
            if (hint != null) ...[
              const SizedBox(height: AppSpace.tight),
              Text(
                hint!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: p.textFaint),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpace.loose),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Lỗi kèm nút thử lại.
class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorView({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return EmptyView(
      icon: Icons.cloud_off_outlined,
      message: message,
      action: OutlinedButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Thử lại'),
      ),
    );
  }
}

/// Loading đầy list (skeleton đơn giản).
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

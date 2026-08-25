import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Chân danh sách khi cuộn tải thêm: đang tải / còn nữa / đã hết / lỗi.
class LoadMoreFooter extends StatelessWidget {
  final bool loading;
  final bool hasMore;
  final String? error;
  final VoidCallback? onRetry;

  const LoadMoreFooter({
    super.key,
    this.loading = false,
    this.hasMore = false,
  }) : error = null,
       onRetry = null;

  /// Tải thêm hỏng: hiện lý do + nút thử lại, KHÔNG spinner — spinner quay
  /// mãi khi mạng đứt là dối người dùng.
  const LoadMoreFooter.error({
    super.key,
    required String message,
    required VoidCallback this.onRetry,
  }) : error = message,
       loading = false,
       hasMore = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.loose),
      child: Center(child: _child(context, p, theme)),
    );
  }

  Widget _child(BuildContext context, AppPalette p, ThemeData theme) {
    final message = error;
    if (message != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: p.warn),
          ),
          const SizedBox(height: AppSpace.tight),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Thử lại'),
          ),
        ],
      );
    }
    if (loading) {
      return const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2.5),
      );
    }
    if (hasMore) {
      return Text(
        'Cuộn tiếp để tải thêm',
        style: theme.textTheme.bodySmall?.copyWith(color: p.textFaint),
      );
    }
    return Text(
      'Đã hết',
      style: theme.textTheme.bodySmall?.copyWith(color: p.textFaint),
    );
  }
}

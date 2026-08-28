import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../services/account/account_controller.dart';
import '../../theme/tokens.dart';

/// Khối hồ sơ khi đã đăng nhập: avatar + tên/email + hàng thông tin + đăng xuất.
class AccountProfile extends StatelessWidget {
  final AppUser user;
  const AccountProfile({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpace.page),
      children: [
        // Avatar tròn từ chữ cái đầu — không có ảnh thật nên đừng kéo avatar
        // với URL rỗng, dựng một khối màu hiền với chữ đầu.
        CircleAvatar(
          radius: 40,
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Text(
            user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
            style: theme.textTheme.headlineMedium?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.normal),
        Text(
          user.name,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (user.email.isNotEmpty) ...[
          const SizedBox(height: AppSpace.xs),
          Text(
            user.email,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
        const SizedBox(height: AppSpace.section),
        Text(
          'Đã sẵn sàng cho đồng bộ nhiều máy (sắp có) — phiên đăng nhập được '
          'giữ an toàn trên máy này.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.outline,
          ),
        ),
        const SizedBox(height: AppSpace.section),
        FilledButton.tonalIcon(
          onPressed: () => _confirmLogout(context),
          icon: const Icon(Icons.logout),
          label: const Text('Đăng xuất'),
        ),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất?'),
        content: const Text('Bạn sẽ cần đăng nhập lại để dùng tài khoản.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (ok == true) await AccountController.instance.logout();
  }
}

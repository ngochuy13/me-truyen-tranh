import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../services/account/account_controller.dart';
import '../../theme/tokens.dart';
import '../../widgets/glass_card.dart';
import 'premium_badge.dart';
import 'stat_row.dart';

/// Khối hồ sơ khi đã đăng nhập: avatar + tên/email + badge Premium + card thống
/// kê (cấp độ/hạng/trạng thái) + đăng xuất.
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
        if (user.isPremium) ...[
          const SizedBox(height: AppSpace.normal),
          const Center(child: PremiumBadge()),
        ],
        const SizedBox(height: AppSpace.section),
        // Card thống kê tài khoản — cùng ngôn ngữ `StatRow` của chu: cấp độ,
        // hạng, trạng thái. Hồ sơ serverless chỉ điền mặc định hiền (level 0,
        // rank rỗng), nhưng badge Premium vẫn sáng nếu phiên báo quyền.
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              StatRow(
                icon: Icons.military_tech_outlined,
                label: 'Cấp độ',
                value: 'Lv.${user.level}',
              ),
              if (user.rank.isNotEmpty)
                StatRow(
                  icon: Icons.workspace_premium_outlined,
                  label: 'Hạng',
                  value: user.rank,
                ),
              StatRow(
                icon: Icons.star_outline,
                label: 'Trạng thái',
                value: user.isPremium ? 'Premium' : 'Thường',
                last: true,
              ),
            ],
          ),
        ),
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

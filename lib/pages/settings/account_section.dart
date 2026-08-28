import 'package:flutter/material.dart';

import '../../services/account/account_controller.dart';
import '../../theme/tokens.dart';
import '../account/account_page.dart';

/// Mục Tài khoản trong Cài đặt: bật/tắt tính năng + lối vào màn Tài khoản.
///
/// Khi bật, mở màn con từ đây (vì màn Tài khoản chỉ nên lộ khi tính năng bật).
class AccountSection extends StatefulWidget {
  const AccountSection({super.key});

  @override
  State<AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends State<AccountSection> {
  bool _enabled = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final enabled = await AccountController.instance.load();
    if (!mounted) return;
    setState(() => _enabled = enabled);
  }

  Future<void> _toggle(bool value) async {
    setState(() => _enabled = value);
    await AccountController.instance.setEnabled(value);
  }

  String _subtitle(BuildContext context) =>
      AccountController.instance.isLoggedIn ? 'Đã đăng nhập' : 'Tắt';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: AccountController.instance.userListenable,
      builder: (context, _) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          Icons.account_circle_outlined,
          color: context.palette.accentOnSurface,
        ),
        title: Text('Tài khoản', style: theme.textTheme.titleSmall),
        subtitle: Text(_subtitle(context), style: theme.textTheme.bodySmall),
        trailing: Switch(value: _enabled, onChanged: _toggle),
        onTap: _enabled
            ? () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const AccountPage()))
            : null,
      ),
    );
  }
}

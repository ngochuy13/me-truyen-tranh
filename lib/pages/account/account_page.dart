import 'package:flutter/material.dart';

import '../../services/account/account_controller.dart';
import 'account_login_form.dart';
import 'account_profile.dart';

/// Màn Tài khoản: chưa đăng nhập thì form đăng nhập/đăng ký, đã đăng nhập thì
/// hồ sơ. Lắng nghe [AccountController] để tự đổi khi trạng thái thay đổi.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: AccountController.instance.userListenable,
          builder: (context, _) {
            final user = AccountController.instance.user;
            if (user != null) return AccountProfile(user: user);
            return const AccountLoginForm();
          },
        ),
      ),
    );
  }
}

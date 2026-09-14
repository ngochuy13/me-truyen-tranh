import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/account/account_controller.dart';
import '../../services/account/firebase_auth_rest.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_logo.dart';

/// Biểu mẫu đăng nhập / đăng ký — điều hướng giữa 2 chế độ bằng nút chuyển.
class AccountLoginForm extends StatefulWidget {
  const AccountLoginForm({super.key});

  @override
  State<AccountLoginForm> createState() => _AccountLoginFormState();
}

class _AccountLoginFormState extends State<AccountLoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _register = false; // false = đăng nhập, true = đăng ký
  String? _error;

  @override
  void initState() {
    super.initState();
    _prefillEmail();
  }

  /// Điền sẵn email của lần đăng nhập trước: phiên Firebase hay hết hạn nên
  /// biểu mẫu này hiện lại rất thường xuyên, bắt gõ lại địa chỉ mỗi lần là
  /// hành người dùng. Đọc từ đĩa nên bất đồng bộ — bỏ qua nếu người dùng đã
  /// kịp gõ vào ô.
  Future<void> _prefillEmail() async {
    final email = await AccountController.instance.lastEmail();
    if (!mounted || email.isEmpty || _email.text.isNotEmpty) return;
    _email.text = email;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    final c = AccountController.instance;
    try {
      if (_register) {
        await c.register(_email.text, _password.text);
      } else {
        await c.login(_email.text, _password.text);
      }
      // Chỉ chốt phiên autofill khi máy chủ đã nhận: đây là tín hiệu để iOS
      // Keychain / Android Autofill hỏi "lưu mật khẩu?". Chốt sớm hơn là lưu
      // nhầm cả mật khẩu gõ sai.
      TextInput.finishAutofillContext();
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Đăng nhập thất bại: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        AccountController.instance.userListenable,
        AccountController.instance.busyListenable,
      ]),
      builder: (context, _) {
        final ac = AccountController.instance;
        final busy = ac.isBusy;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.page),
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 24),
                  const Center(child: AppLogo(size: 68)),
                  const SizedBox(height: 16),
                  Text(
                    _register ? 'Tạo tài khoản' : 'Đăng nhập Mê Truyện Tranh',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 28),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    enabled: !busy,
                    autofillHints: const [
                      AutofillHints.username,
                      AutofillHints.email,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Email không hợp lệ'
                        : null,
                  ),
                  const SizedBox(height: AppSpace.normal),
                  TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    enabled: !busy,
                    autofillHints: [
                      _register
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'Mật khẩu',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: _obscure ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                        icon: Icon(
                          _obscure ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Nhập mật khẩu' : null,
                  ),
                  if (!ac.isConfigured) ...[
                    const SizedBox(height: AppSpace.normal),
                    Text(
                      'Chưa cấu hình Firebase API key — đổ vào config.dart là '
                      'chạy (xem Cài đặt → Tài khoản).',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: AppSpace.normal),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpace.section),
                  FilledButton(
                    onPressed: busy ? null : _submit,
                    child: busy
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_register ? 'Đăng ký' : 'Đăng nhập'),
                  ),
                  const SizedBox(height: AppSpace.tight),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            _register = !_register;
                            _error = null;
                          }),
                    child: Text(
                      _register
                          ? 'Đã có tài khoản? Đăng nhập'
                          : 'Chưa có tài khoản? Đăng ký',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

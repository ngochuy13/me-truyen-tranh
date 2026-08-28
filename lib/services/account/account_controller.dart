import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/app_user.dart';
import 'firebase_auth_rest.dart';

/// Phiên đã lưu trên máy — đủ cả 3 phần mới coi là hợp lệ, thiếu 1 thì không
/// có cách đăng nhập lại (coi như chưa đăng nhập, [restore] bỏ qua).
class StoredSession {
  final String idToken;
  final String refreshToken;
  final String userId;
  const StoredSession({
    required this.idToken,
    required this.refreshToken,
    required this.userId,
  });
}

/// Quản lý trạng thái đăng nhập tài khoản (email + mật khẩu, Firebase REST).
///
/// App serverless nên `FirebaseAuthRest` là toàn bộ tầng xác thực — hồ sơ
/// [AppUser] được dựng hiền từ phiên Firebase (id làm nguồn, các trường phụ để
/// mặc định), không cần backend riêng để `fetchAccount`. UI đọc [user] qua
/// [ValueListenable] để dựng lại khi đăng nhập/đăng xuất.
class AccountController {
  AccountController._();
  static final AccountController instance = AccountController._();

  static const _enabledKey = 'account_enabled';
  static const _tokenKey = 'auth_token';
  static const _refreshKey = 'auth_refresh_token';
  static const _uidKey = 'auth_user_id';

  final ValueNotifier<AppUser?> _user = ValueNotifier(null);
  final ValueNotifier<bool> _busy = ValueNotifier(false);

  /// Đối tượng thật để gọi Firebase — thay trong test bằng [forTest].
  FirebaseAuthRest auth = FirebaseAuthRest();

  /// Phiên đã lưu trong bộ nhớ — [load] nạp từ đĩa lúc khởi động. Trả về `null`
  /// khi chưa đăng nhập hoặc phiên thiếu thành phần.
  StoredSession? _session;

  ValueListenable<AppUser?> get userListenable => _user;
  ValueListenable<bool> get busyListenable => _busy;

  AppUser? get user => _user.value;
  bool get isLoggedIn => _user.value != null;
  bool get isBusy => _busy.value;

  /// API key cấu hình chưa — UI báo "chưa đổ key" thay vì để người dùng tưởng
  /// app hỏng khi bấm đăng nhập mà chỉ thấy lỗi mạng.
  bool get isConfigured => auth.isConfigured;

  /// Có phiên đã lưu nhưng chưa lấy lại được hồ sơ (mạng hỏng lúc khởi động) —
  /// bấm lại [restore] là xong.
  bool get canRetryRestore => _user.value == null && _session != null;

  /// Đọc trạng thái bật/tắt từ đĩa — gọi lúc khởi động để UI biết có hiện màn
  /// Tài khoản không.
  Future<bool> load() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_enabledKey) ?? false;
  }

  /// Bật/tắt tính năng tài khoản (Cài đặt). Tắt thì tự đăng xuất khỏi máy.
  Future<void> setEnabled(bool value) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_enabledKey, value);
    if (!value) await logout();
    notifyUser();
  }

  /// Khôi phục phiên đã lưu — gọi lúc khởi động và lúc vào màn cần đăng nhập.
  ///
  /// Đọc phiên từ đĩa; lỗi mạng thì **giữ** phiên ([canRetryRestore] true) để
  /// người dùng bấm lại thay vì bị đăng xuất oan, còn token vẫn dùng tốt.
  Future<void> restore() async {
    final s = await _readSession();
    if (s == null) return;
    _session = s;
    _setBusy(true);
    try {
      _user.value = await _fetchUser(s);
    } catch (_) {
      // Nuốt im: restore thất bại vì mất mạng/500 — phiên để đó, UI báo qua
      // canRetryRestore chứ không xoá mất tiến trình người dùng.
    } finally {
      _setBusy(false);
    }
  }

  /// Đăng nhập bằng email + mật khẩu.
  Future<void> login(String email, String password) =>
      _authenticate(() => auth.signIn(email, password));

  /// Đăng ký tài khoản mới rồi đăng nhập luôn.
  Future<void> register(String email, String password) =>
      _authenticate(() => auth.signUp(email, password));

  Future<void> _authenticate(Future<FirebaseSession> Function() action) async {
    _setBusy(true);
    try {
      final s = await action();
      _session = StoredSession(
        idToken: s.idToken,
        refreshToken: s.refreshToken,
        userId: s.localId,
      );
      await _saveSession();
      _user.value = AppUser.fromSession(localId: s.localId);
      notifyUser();
    } finally {
      _setBusy(false);
    }
  }

  /// Đăng xuất: xoá phiên trên đĩa + trạng thái.
  Future<void> logout() async {
    _session = null;
    await _clearSession();
    _user.value = null;
    notifyUser();
  }

  /// Dựng [AppUser] từ phiên đã lưu. Vì serverless không có backend lấy hồ sơ
  /// phong phú, dùng id hiền — phần thật đợi tích hợp backend sau.
  Future<AppUser> _fetchUser(StoredSession s) async =>
      AppUser.fromSession(localId: s.userId);

  /// Đổi backend [FirebaseAuthRest] (test) — chỉ gọi trước khi app thật dùng.
  @visibleForTesting
  void forTest({FirebaseAuthRest? auth}) {
    if (auth != null) this.auth = auth;
    _session = null;
    _user.value = null;
    notifyUser();
  }

  // ——— lưu/đọc phiên qua SharedPreferences ———

  Future<void> _saveSession() async {
    final s = _session;
    if (s == null) return;
    final p = await SharedPreferences.getInstance();
    await p.setString(_tokenKey, s.idToken);
    await p.setString(_refreshKey, s.refreshToken);
    await p.setString(_uidKey, s.userId);
  }

  Future<void> _clearSession() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_tokenKey);
    await p.remove(_refreshKey);
    await p.remove(_uidKey);
  }

  Future<StoredSession?> _readSession() async {
    final p = await SharedPreferences.getInstance();
    final t = p.getString(_tokenKey);
    final r = p.getString(_refreshKey);
    final u = p.getString(_uidKey);
    if (t == null || t.isEmpty || r == null || u == null) return null;
    return StoredSession(idToken: t, refreshToken: r, userId: u);
  }

  void notifyUser() => _user.value = _user.value;
  void _setBusy(bool v) => _busy.value = v;
}

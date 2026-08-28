import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_code.dart';

/// Phần trạng thái đồng bộ nằm lại trên máy giữa các lần mở app.
///
/// Cố ý **tách khỏi** gói dữ liệu đồng bộ: mã đồng bộ và refresh token là thứ
/// của riêng máy này, đẩy chúng lên Firestore thì chẳng khác nào cất chìa khoá
/// trong ổ.
///
/// Nạp phiên SharedPreferences một lần lúc khởi động ([load]) rồi đọc trực tiếp
/// — đúng lối singleton của các store khác trong app.
class SyncStore {
  SyncStore._();
  static final SyncStore instance = SyncStore._();

  static const _kCode = 'sync_code';
  static const _kRefreshToken = 'sync_refresh_token';
  static const _kLastAt = 'sync_last_at';
  static const _kFingerprint = 'sync_fingerprint';
  static const _kDevice = 'sync_device';

  SharedPreferences? _sp;
  bool _loaded = false;

  bool get loaded => _loaded;

  /// Nạp instance — gọi một lần lúc khởi động.
  Future<void> load() async {
    if (_loaded) return;
    _sp = await SharedPreferences.getInstance();
    _loaded = true;
  }

  SharedPreferences get _prefs {
    final sp = _sp;
    if (sp == null) {
      throw StateError('SyncStore chưa được load() — gọi ở khởi động app.');
    }
    return sp;
  }

  /// Mã đồng bộ đang dùng; `null` nghĩa là chưa bật.
  SyncCode? get code => SyncCode.tryParse(_prefs.getString(_kCode) ?? '');

  Future<void> saveCode(SyncCode code) async {
    // Đổi mã là trỏ sang document khác -> dấu vân tay cũ vô nghĩa, xoá đi cho
    // lần đồng bộ đầu chắc chắn đẩy lên.
    await _prefs.remove(_kFingerprint);
    await _prefs.setString(_kCode, code.normalized);
  }

  /// Refresh token của user ẩn danh Firebase. Giữ lại để lần sau khỏi tạo user
  /// mới — mỗi lần `signInAnonymously` là thêm một tài khoản rác trong project.
  String? get refreshToken => _prefs.getString(_kRefreshToken);

  Future<void> saveRefreshToken(String token) async {
    await _prefs.setString(_kRefreshToken, token);
  }

  DateTime? get lastSyncAt {
    final ms = _prefs.getInt(_kLastAt);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> saveLastSyncAt(DateTime at) async {
    await _prefs.setInt(_kLastAt, at.millisecondsSinceEpoch);
  }

  /// Dấu vân tay của gói dữ liệu **lần cuối đẩy lên thành công**.
  ///
  /// Đây là thứ giữ cho app nằm trong hạn mức miễn phí: không có nó thì mỗi lần
  /// mở app là một lượt ghi, dù chẳng đọc thêm chữ nào.
  String? get fingerprint => _prefs.getString(_kFingerprint);

  Future<void> saveFingerprint(String value) async {
    await _prefs.setString(_kFingerprint, value);
  }

  /// Tên máy hiện trong UI ("đồng bộ lần cuối từ ..."). Sinh một lần rồi giữ,
  /// có đuôi ngẫu nhiên để hai máy cùng hệ điều hành không trùng tên.
  String get deviceName {
    final saved = _prefs.getString(_kDevice);
    if (saved != null && saved.isNotEmpty) return saved;
    final rng = Random.secure();
    final suffix = List.generate(
      4,
      (_) => SyncCode.alphabet[rng.nextInt(SyncCode.alphabet.length)],
    ).join();
    final name = '${_platformName()}-$suffix';
    _prefs.setString(_kDevice, name); // ghi nền, đọc lần sau là có
    return name;
  }

  /// Tắt đồng bộ: quên sạch mã, phiên và dấu vết. Dữ liệu đọc trên máy **không**
  /// bị đụng tới — tắt đồng bộ không phải là xoá truyện.
  Future<void> clear() async {
    await _prefs.remove(_kCode);
    await _prefs.remove(_kRefreshToken);
    await _prefs.remove(_kLastAt);
    await _prefs.remove(_kFingerprint);
  }

  static String _platformName() {
    try {
      if (Platform.isAndroid) return 'Android';
      if (Platform.isIOS) return 'iPhone';
      if (Platform.isWindows) return 'Windows';
      if (Platform.isMacOS) return 'Mac';
      if (Platform.isLinux) return 'Linux';
    } catch (_) {
      // Nền tảng lạ (hoặc test) -> tên chung, không đáng để hỏng cả luồng.
    }
    return 'Máy';
  }

  /// Đưa singleton về trạng thái chưa load (chỉ dùng trong test).
  @visibleForTesting
  void resetForTest() {
    _loaded = false;
    _sp = null;
  }
}

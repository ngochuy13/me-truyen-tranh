import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'persist.dart';

/// Thư mục người dùng chọn để chứa truyện tải về.
///
/// Áp cho toàn bộ nội dung tải: ảnh chương + file CBZ xuất ra **cùng các file
/// JSON trạng thái** (tủ truyện, lịch sử, manifest) — đem theo chúng để khi
/// đổi thư mục, tủ truyện/lịch sử/đã tải không mất và vẫn nằm cạnh ảnh. Khi
/// chưa chọn gì thì mọi thứ nằm trong Documents của app như trước.
class StorageSettings {
  StorageSettings._();
  static final StorageSettings instance = StorageSettings._();

  static const String _key = 'download_root';

  /// Thư mục đang dùng. UI lắng nghe để vẽ lại khi đổi.
  final ValueNotifier<String> root = ValueNotifier<String>('');

  String _defaultRoot = '';

  /// Mặc định của nền tảng (thư mục Documents của app).
  String get defaultRoot => _defaultRoot;

  bool get isDefault => root.value == _defaultRoot;

  Future<void> load() async {
    _defaultRoot = (await getApplicationDocumentsDirectory()).path;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    root.value = (saved == null || saved.isEmpty) ? _defaultRoot : saved;
  }

  /// Thư mục đang dùng, tự giải mặc định nếu [load] chưa kịp chạy.
  ///
  /// Không có bước này thì `root.value` rỗng sẽ thành đường dẫn `/manga` ngay
  /// gốc ổ đĩa — vừa sai vừa nguy hiểm.
  Future<String> effectiveRoot() async {
    if (root.value.isNotEmpty) return root.value;
    await load();
    return root.value;
  }

  /// Đổi thư mục. Ném nếu không tạo/ghi được — nơi gọi báo lại cho người dùng
  /// thay vì lặng lẽ nhận một đường dẫn hỏng rồi tải hụt về sau.
  ///
  /// Khi thư mục thật sự đổi: đem các file JSON trạng thái từ thư mục cũ sang
  /// thư mục mới (xem [migrateStateFiles]).
  Future<void> setRoot(String path) async {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return resetRoot();
    await _ensureWritable(trimmed);
    final old = effectiveRootOrNull;
    root.value = trimmed;
    if (old != null && old != trimmed) await _migrateStateFiles(old);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, trimmed);
  }

  Future<void> resetRoot() async {
    if (_defaultRoot.isEmpty) await load();
    final old = effectiveRootOrNull;
    root.value = _defaultRoot;
    // Đang ở thư mục tự chọn -> quay về Documents: kéo các file JSON theo về.
    if (old != null && old != _defaultRoot) await _migrateStateFiles(old);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  /// Thư mục đang dùng, hoặc null nếu [load] chưa chạy (chưa biết Documents).
  String? get effectiveRootOrNull {
    final value = root.value;
    return value.isEmpty ? null : value;
  }

  /// Đem các file JSON trạng thái đang có từ [oldRoot] sang thư mục hiện tại
  /// ([root.value]). Chỉ copy file tồn tại; bỏ qua file đích đã có (đích là
  /// bản mới hơn). Không xoá bản cũ — người dùng còn quay lại thư mục đó.
  Future<void> _migrateStateFiles(String oldRoot) async {
    await Directory(root.value).create(recursive: true);
    for (final name in PersistFile.stateFiles) {
      final from = File('$oldRoot${Platform.pathSeparator}$name.json');
      if (!await from.exists()) continue;
      final to = File('${root.value}${Platform.pathSeparator}$name.json');
      if (await to.exists()) continue; // đích có bản mới hơn, chừa lại.
      await from.copy(to.path);
    }
  }

  /// Tạo thư mục nếu chưa có, rồi thử ghi thật một file.
  ///
  /// `Directory.create` thành công vẫn chưa chắc ghi được: trên macOS có
  /// sandbox, hay thư mục chỉ-đọc, lỗi chỉ lộ ra lúc tải chương đầu tiên.
  static Future<void> _ensureWritable(String path) async {
    final dir = Directory(path);
    if (!await dir.exists()) await dir.create(recursive: true);
    final probe = File('${dir.path}${Platform.pathSeparator}.write_test');
    try {
      await probe.writeAsString('ok', flush: true);
    } finally {
      if (await probe.exists()) await probe.delete();
    }
  }
}

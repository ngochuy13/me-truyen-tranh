import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Thư mục người dùng chọn để chứa truyện tải về.
///
/// Chỉ áp cho **nội dung tải** (ảnh chương + file CBZ xuất ra) — thứ có thể
/// phình lên vài GB nên người dùng cần quyền đẩy sang ổ khác. Mấy file JSON
/// trạng thái (tủ truyện, lịch sử, manifest) vẫn nằm trong vùng của app: đem
/// chúng đi theo là đổi thư mục xong mất sạch tủ truyện.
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
  Future<void> setRoot(String path) async {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return resetRoot();
    await _ensureWritable(trimmed);
    root.value = trimmed;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, trimmed);
  }

  Future<void> resetRoot() async {
    if (_defaultRoot.isEmpty) await load();
    root.value = _defaultRoot;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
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

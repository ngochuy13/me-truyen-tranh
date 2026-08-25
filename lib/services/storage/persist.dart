import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'storage_settings.dart';

/// Helper lưu/đọc một file JSON trong thư mục ứng dụng.
class PersistFile {
  PersistFile._();

  /// Thư mục trạng thái của app (tủ truyện, lịch sử, manifest tải).
  ///
  /// **Cố định trong vùng của app**, không đi theo thư mục tải mà người dùng
  /// chọn: đem theo là đổi thư mục xong mất sạch tủ truyện và lịch sử đọc.
  static Future<Directory> _root() async =>
      await getApplicationDocumentsDirectory();

  /// Thư mục gốc truyện đã tải — theo lựa chọn trong Cài đặt.
  static Future<Directory> mangaRoot() =>
      _contentDir('manga');

  /// Thư mục chứa file CBZ xuất ra.
  static Future<Directory> exportRoot() => _contentDir('exported');

  static Future<Directory> _contentDir(String name) async {
    final root = await StorageSettings.instance.effectiveRoot();
    final dir = Directory('$root${Platform.pathSeparator}$name');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<String> fileFor(String name) async {
    final root = await _root();
    return '${root.path}/$name.json';
  }

  static Future<Map<String, dynamic>> readMap(String name) async {
    final file = File(await fileFor(name));
    if (!await file.exists()) return {};
    try {
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      return decoded is Map ? decoded.map((k, v) => MapEntry('$k', v)) : {};
    } catch (_) {
      return {};
    }
  }

  static Future<void> writeMap(String name, Map<String, dynamic> data) async {
    final file = File(await fileFor(name));
    await file.writeAsString(jsonEncode(data), flush: true);
  }
}

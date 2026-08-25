import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Helper lưu/đọc một file JSON trong thư mục ứng dụng.
class PersistFile {
  PersistFile._();

  /// Thư mục gốc dữ liệu (documents) của app.
  static Future<Directory> _root() async =>
      await getApplicationDocumentsDirectory();

  /// Thư mục gốc truyện đã tải — dùng cho download/offline.
  static Future<Directory> mangaRoot() async {
    final dir = Directory('${(await _root()).path}/manga');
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

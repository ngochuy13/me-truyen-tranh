import 'dart:convert';
import 'dart:io';

import 'storage_settings.dart';

/// Helper lưu/đọc một file JSON trạng thái.
///
/// Đây là **mối nối duy nhất** định vị các file JSON (tủ truyện, lịch sử,
/// manifest tải): chúng nằm dưới thư mục tải mà người dùng chọn (xem
/// [_root]), đi theo khi đổi thư mục (migration đặt trong
/// [StorageSettings.setRoot]/[resetRoot]).
///
/// Lưu ý: các store (LibraryStore/HistoryStore/DownloadManager) đọc một lần
/// trong `load()`/`init()` và giữ bản trong bộ nhớ. Sau khi đổi thư mục, dữ
/// liệu đã được copy sang thư mục mới — dữ liệu này chỉ được nạp lại khi app
/// khởi động lại (hoặc gọi lại `load`/`init`), phù hợp với cách app đã chạy
/// từ trước.
class PersistFile {
  PersistFile._();

  /// Các file JSON trạng thái (tủ truyện, lịch sử, manifest tải) đặt tên.
  static const List<String> stateFiles = ['downloads', 'library', 'history'];

  /// Thư mục gốc chứa file JSON trạng thái — **theo thư mục tải** mà người dùng
  /// chọn, để chúng nằm cạnh ảnh chương đã tải. Khi chưa chọn (hoặc về mặc
  /// định) thì là thư mục Documents của app như trước.
  static Future<String> _root() async =>
      await StorageSettings.instance.effectiveRoot();

  /// Thư mục gốc truyện đã tải — theo lựa chọn trong Cài đặt.
  static Future<Directory> mangaRoot() => _contentDir('manga');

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
    return '$root${Platform.pathSeparator}$name.json';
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

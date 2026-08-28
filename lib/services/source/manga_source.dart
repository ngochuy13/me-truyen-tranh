import 'package:shared_preferences/shared_preferences.dart';

import 'source_capabilities.dart';
import 'source_catalog.dart';

export 'source_catalog.dart' show MangaSource;
export 'source_capabilities.dart' show SourceCapabilities;

/// Đăng ký các nguồn có sẵn — danh sách metadata nằm trong [sourceCatalog]
/// (`source_catalog.dart`), phần này chỉ xử lý query/state.
///
/// TODO(BE): mới `mangadex`, `truyenqq`, `nettruyengg`, `nettruyenar` có backend
/// thật trong Flutter. Các nguồn còn lại là metadata-placeholder để hiển thị;
/// chúng không lọt vào [supported] nên người dùng không chọn được.
abstract final class SourceRegistry {
  static const List<MangaSource> all = sourceCatalog;

  /// Các nguồn có backend chạy thật — đây là thứ UI cho người dùng chọn.
  static List<MangaSource> get supported =>
      all.where((s) => s.hasBackend).toList();

  /// Nguồn mặc định khi mở app lần đầu (chưa có lựa chọn lưu).
  static MangaSource get fallback {
    for (final s in supported) {
      if (s.id == 'truyenqq') return s;
    }
    return supported.first;
  }

  /// Khả năng của nguồn đang chọn — tiện cho UI hỏi "nguồn này có X không".
  static SourceCapabilities capabilitiesOf(MangaSource? s) =>
      s?.capabilities ?? const SourceCapabilities();

  static MangaSource byId(String? id) {
    for (final s in supported) {
      if (s.id == id) return s;
    }
    return fallback;
  }
}

/// Nhớ nguồn đang chọn (shared_preferences).
class SourceStore {
  static const String _key = 'active_source';

  static Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key);
  }

  static Future<void> write(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, id);
  }
}

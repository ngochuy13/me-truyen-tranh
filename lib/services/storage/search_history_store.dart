import 'package:shared_preferences/shared_preferences.dart';

/// Lịch sử tìm kiếm — persist qua `shared_preferences`, mới nhất trước, tối đa
/// `maxEntries` phần tử.
///
/// Tách logic merge/dedupe ra hàm tĩnh [merge] (thuần, dễ test) để lớp này chỉ
/// lo đọc/ghi persistence.
class SearchHistoryStore {
  SearchHistoryStore._();
  static final SearchHistoryStore instance = SearchHistoryStore._();

  static const String _key = 'search_history';

  /// Giới hạn cứng của danh sách — hơn nữa thì cắt bớt phần cũ nhất.
  static const int maxEntries = 8;

  /// Gộp một từ khoá mới vào lịch sử: bỏ rỗng/whitespace, dedupe không phân
  /// biệt hoa thường, từ mới đứng đầu, cắt còn [maxEntries].
  static List<String> merge(List<String> current, String query) {
    final kw = query.trim();
    if (kw.isEmpty) return List.of(current);
    final lower = kw.toLowerCase();
    final rest = current.where((e) => e.toLowerCase() != lower).toList();
    return [kw, ...rest].take(maxEntries).toList();
  }

  /// Lịch sử hiện hành (mới nhất trước). Đọc trực tiếp từ prefs mỗi lần để
  /// không cần cache RAM — danh sách ngắn, và tránh trôi giữa prefs và bộ nhớ.
  Future<List<String>> get history async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key) ?? const [];
  }

  /// Thêm một từ khoá vào đầu lịch sử (dedupe + cắt max) rồi ghi xuống.
  Future<void> add(String query) async {
    final prefs = await SharedPreferences.getInstance();
    final merged = merge(prefs.getStringList(_key) ?? const [], query);
    await prefs.setStringList(_key, merged);
  }

  /// Xoá phần tử ở chỉ số (từ khoá) đã cho.
  Future<void> removeAt(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final list = List<String>.of(prefs.getStringList(_key) ?? const []);
    if (index < 0 || index >= list.length) return;
    list.removeAt(index);
    await prefs.setStringList(_key, list);
  }

  /// Xoá toàn bộ lịch sử.
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  /// Thay toàn bộ lịch sử bằng bản khác (dùng khi khôi phục cài đặt sao lưu).
  Future<void> replaceAll(Iterable<String> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, items.take(maxEntries).toList());
  }
}

import 'package:flutter/foundation.dart';

import '../source/manga_source.dart';

/// Tập nguồn **đang bật** — `SourceRegistry.supported` trừ những nguồn người
/// dùng đã tắt.
///
/// Đây là phạm vi trang chủ và tìm kiếm gom dữ liệu: tắt một nguồn nghĩa là
/// "đừng lấy truyện ở đây nữa", không chỉ là dọn cho danh sách chọn nguồn gọn
/// mắt.
///
/// Tồn tại vì [HiddenSourceStore] đọc/ghi **bất đồng bộ** (SharedPreferences
/// trực tiếp), trong khi `build()` của trang chủ cần biết tập nguồn **ngay**.
/// Lớp này giữ một bản trong bộ nhớ, nạp một lần lúc mở app, và báo cho các
/// màn đang mở mỗi lần tập đó đổi — `RootShell` giữ các tab sống trong
/// `IndexedStack` nên tắt nguồn ở tab Nguồn **không** dựng lại trang chủ.
class ActiveSources extends ChangeNotifier {
  ActiveSources._();

  static final ActiveSources instance = ActiveSources._();

  Set<String> _hidden = const {};

  /// Id các nguồn đang tắt.
  Set<String> get hidden => _hidden;

  /// Nạp trạng thái đã lưu. Gọi một lần lúc mở app, trước khi dựng trang chủ.
  Future<void> load() async {
    _hidden = await HiddenSourceStore.read();
    notifyListeners();
  }

  /// Các nguồn đang bật, theo thứ tự khai trong danh bạ.
  ///
  /// Chỉ xét nguồn **có backend thật** (`supported`): danh bạ còn hàng chục
  /// mục placeholder không chạy được, đưa vào lượt gom là mỗi lượt tải lại ném
  /// một nắm lỗi vô nghĩa.
  List<MangaSource> get list => [
    for (final s in SourceRegistry.supported)
      if (!_hidden.contains(s.id)) s,
  ];

  /// Nguồn này có đang bật không.
  bool isActive(String id) => !_hidden.contains(id);

  /// Tắt / bật lại một nguồn. Trả `false` khi không có gì đổi.
  Future<bool> setHidden(String id, bool hidden) async {
    if (_hidden.contains(id) == hidden) return false;
    _hidden = await HiddenSourceStore.setHidden(id, hidden);
    notifyListeners();
    return true;
  }

  /// Nhận tập mới từ bên ngoài (một vòng đồng bộ vừa trộn dữ liệu máy khác về).
  /// Kho trên đĩa đã được ghi rồi — đây chỉ là đồng bộ lại bản trong bộ nhớ.
  void adopt(Set<String> hidden) {
    if (setEquals(_hidden, hidden)) return;
    _hidden = hidden;
    notifyListeners();
  }
}

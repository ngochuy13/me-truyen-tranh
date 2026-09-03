import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cách xếp danh sách truyện: lưới bìa hay danh sách dòng.
enum MangaViewMode {
  /// Lưới bìa — mặc định. Nhận truyện bằng bìa nhanh hơn bằng tên.
  grid,

  /// Danh sách dòng — bìa nhỏ, nhưng đọc được tên đầy đủ, tác giả và thể loại.
  list;

  String get label => this == MangaViewMode.grid ? 'Lưới bìa' : 'Danh sách';
}

/// Lựa chọn lưới/danh sách, **nhớ giữa các lần mở app**.
///
/// Người thích danh sách thường thích nó ở mọi màn: dùng chung một notifier cho
/// cả Truyện mới, Tìm kiếm và Tủ truyện thay vì mỗi màn một `setState` riêng —
/// đổi ở đâu là đổi ở đó, không phải chỉnh lại ba lần.
///
/// Ghi đĩa là *phụ*: hỏng thì lựa chọn vẫn áp dụng cho phiên đang chạy, chỉ là
/// không nhớ được cho lần sau. Không có lý do gì để chặn UI vì việc đó.
class ViewModeStore {
  ViewModeStore._();
  static final ViewModeStore instance = ViewModeStore._();

  static const String _key = 'manga_view_mode';

  final ValueNotifier<MangaViewMode> mode = ValueNotifier(MangaViewMode.grid);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      mode.value = prefs.getString(_key) == MangaViewMode.list.name
          ? MangaViewMode.list
          : MangaViewMode.grid;
    } catch (_) {
      // Giữ mặc định lưới.
    }
  }

  Future<void> set(MangaViewMode next) async {
    if (mode.value == next) return;
    mode.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, next.name);
    } catch (_) {
      // Đã đổi trong bộ nhớ rồi — không nhớ được cho lần sau cũng không sao.
    }
  }

  Future<void> toggle() => set(
    mode.value == MangaViewMode.grid ? MangaViewMode.list : MangaViewMode.grid,
  );
}

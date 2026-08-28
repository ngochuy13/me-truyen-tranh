/// Cache chương trong **một phiên đọc**, không ghi đĩa.
///
/// Khi người dùng lướt Next/Prev, có cache sẵn là vào chương mới `tức thì`
/// thay vì chờ kéo ảnh về lại từ mạng. Nhẹ (vài trăm KB một chương) nên để
/// trong RAM là đủ — ghi đĩa chỉ tốn thời gian và đĩa cho thứ dùng một lần
/// rồi bỏ.
///
/// Dung lượng giới hạn theo số chương (LRU) thay vì theo byte: tổng dung lượng
/// mỗi chương co giãn không lường trước được (độ nén ảnh khác nhau), nên chặt
/// theo "mấy chương gần nhất" là đơn giản và đủ cho nhu cầu đi quanh vài
/// chương liên tiếp.
class ReaderChapterCache {
  ReaderChapterCache({this.capacity = 4});

  final int capacity;

  /// Một chương đã cache: danh sách trang + có phải đọc từ đĩa (offline) không.
  /// Offline khác network ở cách `ReaderPageImage` render (file vs url), nên
  /// phải nhớ kèm để render lại đúng cách khi quay về chương đã đọc.
  final Map<String, ({List<String> pages, bool offline})> _pages =
      <String, ({List<String> pages, bool offline})>{};

  /// Có [chapterId] trong cache không — khác [get] ở chỗ không làm đổi thứ tự
  /// LRU. Dùng để tránh prefetch lại chương đã có.
  bool contains(String chapterId) => _pages.containsKey(chapterId);

  /// Trả trang + cờ offline của [chapterId], `null` nếu chưa cache.
  ({List<String> pages, bool offline})? get(String chapterId) {
    final entry = _pages.remove(chapterId);
    if (entry == null) return null;
    _pages[chapterId] = entry;
    return entry;
  }

  void put(String chapterId, List<String> pages, {required bool offline}) {
    _pages.remove(chapterId);
    _pages[chapterId] = (pages: pages, offline: offline);
    while (_pages.length > capacity) {
      _pages.remove(_pages.keys.first);
    }
  }
}

import 'dart:collection';

/// Cache trong bộ nhớ có thời gian sống (TTL): trả lại dữ liệu đã lưu cho tới
/// khi hết hạn, trước đó sẽ gọi tới [loader] để nạp mới. Dùng cho dữ liệu
/// đọc-nhiều-lần (chi tiết truyện, chương, thống kê) của `MangaApi` để không
/// phải gọi mạng lại mỗi lần rời rồi quay lại màn.
///
/// Không cache ảnh/trang decode — chỗ đó nên qua cache ảnh riêng (đọc-offline).
class TtlCache<K, V> {
  TtlCache({required this.ttl});

  /// Thời gian sống mỗi mục, tính bằng milliseconds.
  final Duration ttl;

  final LinkedHashMap<K, _Entry<V>> _store = LinkedHashMap();

  /// Số mục đang giữ (kể cả hết hạn chưa prune) — dùng cho test/debug.
  int get length => _store.length;

  /// Lấy dữ liệu theo [key]; hết hạn thì tự xoá và gọi [loader] nạp lại.
  Future<V> get(K key, Future<V> Function() loader) async {
    final hit = _store[key];
    if (hit != null && !hit.isExpired) {
      return hit.value;
    }
    _store.remove(key);
    final value = await loader();
    _store[key] = _Entry(value, DateTime.now().add(ttl));
    return value;
  }

  /// Xoá một mục (khi dữ liệu nghi ngờ thay đổi, vd đổi nguồn).
  void invalidate(K key) => _store.remove(key);

  /// Xoá mọi mục — dùng khi đổi nguồn để không trộn dữ liệu giữa các nguồn.
  void clear() => _store.clear();
}

class _Entry<V> {
  const _Entry(this.value, this.expiresAt);
  final V value;
  final DateTime expiresAt;

  /// Chạm đúng mốc hết hạn là đã hết hạn.
  ///
  /// `isAfter` bỏ sót trường hợp bằng nhau — mà đồng hồ Windows chỉ nhích theo
  /// nấc ~15ms, nên hai lần đọc liền nhau thường có cùng một mốc thời gian:
  /// mục TTL ngắn sống thêm được một nhịp và trả về dữ liệu cũ.
  bool get isExpired => !DateTime.now().isBefore(expiresAt);
}

import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../../models/manga.dart';
import 'persist.dart';

/// Thư viện: truyện đã follow (thêm vào "Tủ truyện"). Lưu file JSON.
class LibraryStore extends ChangeNotifier {
  LibraryStore._();
  static final LibraryStore instance = LibraryStore._();

  static const String _file = 'library';
  final LinkedHashMap<String, Manga> _items = LinkedHashMap();
  bool _loaded = false;

  bool get loaded => _loaded;
  List<Manga> get items => _items.values.toList();

  Future<void> load() async {
    if (_loaded) return;
    final raw = await PersistFile.readMap(_file);
    final list = raw['items'] as List? ?? [];
    _items.clear();
    for (final e in list) {
      if (e is Map) {
        _items.putIfAbsent(
          '${e['id']}',
          () => Manga.fromStore(e.cast<String, dynamic>()),
        );
      }
    }
    _loaded = true;
    notifyListeners();
  }

  bool isFollowed(String mangaId) => _items.containsKey(mangaId);

  /// Thêm một truyện vào tủ (không đè truyện đã có) — dùng khi trộn sao lưu.
  void add(Manga manga) => _items.putIfAbsent(manga.id, () => manga);

  /// Ghi đĩa mà không tự báo listener — cho luồng trộn sao lưu gom nhiều mục
  /// rồi lưu một lần rồi báo qua [notifyDataChanged].
  Future<void> saveForBackup() => _save();

  /// Báo listener cho cả nhóm thay đổi (trộn sao lưu) — công khai vì
  /// `notifyListeners` bản thân nó protected.
  void notifyDataChanged() => notifyListeners();

  Future<void> toggle(Manga manga) async {
    if (_items.containsKey(manga.id)) {
      _items.remove(manga.id);
    } else {
      _items[manga.id] = manga;
    }
    await _save();
    notifyListeners();
  }

  Future<void> _save() async {
    await PersistFile.writeMap(_file, {
      'items': _items.values.map((m) => m.toStore()).toList(),
    });
  }

  /// Chỉ dùng trong test — đưa singleton về trạng thái chưa load, tủ truyện
  /// rỗng để mỗi case chạy độc lập từ đĩa sạch.
  @visibleForTesting
  void resetForTest() {
    _loaded = false;
    _items.clear();
  }
}

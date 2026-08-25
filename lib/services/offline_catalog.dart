import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../models/manga.dart';

/// Danh mục truyện tải sẵn (full list từ MangaDex) đóng gói trong app —
/// duyệt/tìm offline không cần gọi mạng.
class OfflineCatalog extends ChangeNotifier {
  OfflineCatalog._();
  static final OfflineCatalog instance = OfflineCatalog._();

  static const String _asset = 'assets/data/manga_full_list.json';

  List<Manga> _all = [];
  bool _loaded = false;
  Future<void>? _loading;
  String? _error;

  bool get loaded => _loaded;

  /// Lý do nạp hỏng (null = không lỗi) — màn Danh mục hiện thay vì quay mãi.
  String? get error => _error;

  List<Manga> get all => _all;
  int get count => _all.length;

  /// Nạp danh mục. Gọi nhiều lần an toàn: lần nạp đang chạy được chia sẻ nên
  /// hai màn cùng mở không đọc asset 1.4MB hai lượt. Lần trước hỏng thì gọi
  /// lại là thử lại — nếu chặn theo mỗi `_loaded`, nút "Thử lại" thành nút giả.
  Future<void> load() {
    if (_loaded && _error == null) return Future.value();
    return _loading ??= _load().whenComplete(() => _loading = null);
  }

  Future<void> _load() async {
    try {
      await _parseAsset();
      _error = null;
    } catch (e) {
      // Không bắt thì exception bay ra khỏi initState: màn Danh mục kẹt
      // spinner vĩnh viễn còn console đỏ lòm.
      _error = 'Không đọc được danh mục offline: $e';
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _parseAsset() async {
    final raw = await rootBundle.loadString(_asset);
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final items = (json['items'] as List?) ?? const [];
    _all = items
        .whereType<Map>()
        .map(
          (e) => Manga(
            id: e['id']?.toString() ?? '',
            title: e['title']?.toString() ?? '',
            status: e['status']?.toString() ?? '',
            year: (e['year'] as num?)?.toInt(),
            rating: (e['rating'] as num?)?.toDouble() ?? 0,
            coverUrl: e['cover']?.toString(),
            authors:
                (e['authors'] as List?)?.whereType<String>().toList() ??
                const [],
            genres:
                (e['genres'] as List?)?.whereType<String>().toList() ??
                const [],
          ),
        )
        .toList();
  }

  /// Lọc theo từ khoá (tên truyện, không phân biệt hoa thường).
  List<Manga> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _all;
    return _all.where((m) => m.title.toLowerCase().contains(q)).toList();
  }
}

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
  bool loaded = false;

  List<Manga> get all => _all;
  int get count => _all.length;

  Future<void> load() async {
    if (loaded) return;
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
    loaded = true;
    notifyListeners();
  }

  /// Lọc theo từ khoá (tên truyện, không phân biệt hoa thường).
  List<Manga> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _all;
    return _all.where((m) => m.title.toLowerCase().contains(q)).toList();
  }
}

import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../../models/chapter.dart';
import '../../models/manga.dart';
import 'persist.dart';

/// Một mục lịch sử đọc — dùng cho "Tiếp tục đọc".
class HistoryEntry {
  final String mangaId;
  final String mangaTitle;
  final String? coverUrl;
  final String chapterId;
  final String chapterTitle;
  final int chapterIndex;
  final int pageIndex;
  final DateTime lastRead;

  const HistoryEntry({
    required this.mangaId,
    required this.mangaTitle,
    this.coverUrl,
    required this.chapterId,
    required this.chapterTitle,
    required this.chapterIndex,
    required this.pageIndex,
    required this.lastRead,
  });

  Map<String, dynamic> toStore() => {
    'mangaId': mangaId,
    'mangaTitle': mangaTitle,
    'cover': coverUrl,
    'chapterId': chapterId,
    'chapterTitle': chapterTitle,
    'chapterIndex': chapterIndex,
    'pageIndex': pageIndex,
    'lastRead': lastRead.toIso8601String(),
  };

  factory HistoryEntry.fromStore(Map<String, dynamic> m) => HistoryEntry(
    mangaId: m['mangaId']?.toString() ?? '',
    mangaTitle: m['mangaTitle']?.toString() ?? '',
    coverUrl: m['cover']?.toString(),
    chapterId: m['chapterId']?.toString() ?? '',
    chapterTitle: m['chapterTitle']?.toString() ?? '',
    chapterIndex: (m['chapterIndex'] as num?)?.toInt() ?? 0,
    pageIndex: (m['pageIndex'] as num?)?.toInt() ?? 0,
    lastRead:
        DateTime.tryParse(m['lastRead']?.toString() ?? '') ?? DateTime.now(),
  );
}

/// Lịch sử đọc + tiến độ. Lưu file JSON, một mục / truyện.
class HistoryStore extends ChangeNotifier {
  HistoryStore._();
  static final HistoryStore instance = HistoryStore._();

  static const String _file = 'history';
  final LinkedHashMap<String, HistoryEntry> _entries = LinkedHashMap();
  bool _loaded = false;

  bool get loaded => _loaded;
  List<HistoryEntry> get entries {
    final list = _entries.values.toList();
    list.sort((a, b) => b.lastRead.compareTo(a.lastRead));
    return list;
  }

  Future<void> load() async {
    if (_loaded) return;
    final raw = await PersistFile.readMap(_file);
    final list = raw['items'] as List? ?? [];
    _entries.clear();
    for (final e in list) {
      if (e is Map) {
        final entry = HistoryEntry.fromStore(e.cast<String, dynamic>());
        _entries[entry.mangaId] = entry;
      }
    }
    _loaded = true;
    notifyListeners();
  }

  /// Mục lịch sử của một truyện — null nếu chưa có.
  HistoryEntry? byId(String mangaId) => _entries[mangaId];

  /// Chèn/ghi đè một mục (dùng khi trộn sao lưu). Không ghi đĩa — caller
  /// quyết [saveForBackup] sau khi gom đủ để chỉ lưu một lần.
  void merge(HistoryEntry entry) => _entries[entry.mangaId] = entry;

  /// Ghi đĩa mà không tự báo listener — cho luồng trộn sao lưu gom nhiều mục
  /// rồi lưu một lần rồi báo qua [notifyDataChanged].
  Future<void> saveForBackup() => _save();

  /// Báo listener cho cả nhóm thay đổi (trộn sao lưu) — công khai vì
  /// `notifyListeners` bản thân nó protected.
  void notifyDataChanged() => notifyListeners();

  /// Ghi nhận đang đọc [chapter] của [manga] ở trang [pageIndex].
  Future<void> record(
    Manga manga,
    Chapter chapter,
    int chapterIndex,
    int pageIndex,
  ) async {
    _entries[manga.id] = HistoryEntry(
      mangaId: manga.id,
      mangaTitle: manga.title,
      coverUrl: manga.coverUrl,
      chapterId: chapter.id,
      chapterTitle: chapter.label(chapterIndex),
      chapterIndex: chapterIndex,
      pageIndex: pageIndex,
      lastRead: DateTime.now(),
    );
    await _save();
    notifyListeners();
  }

  /// Xoá một mục khỏi "Tiếp tục đọc" — trả về mục vừa xoá để caller còn thứ
  /// mà hoàn tác. Vuốt nhầm trên điện thoại là chuyện thường; không giữ lại
  /// bản sao thì tiến độ đọc mất luôn.
  Future<HistoryEntry?> remove(String mangaId) async {
    final removed = _entries.remove(mangaId);
    if (removed == null) return null;
    await _save();
    notifyListeners();
    return removed;
  }

  /// Đặt lại một mục đã xoá (nút "Hoàn tác").
  Future<void> restore(HistoryEntry entry) async {
    _entries[entry.mangaId] = entry;
    await _save();
    notifyListeners();
  }

  Future<void> _save() async {
    await PersistFile.writeMap(_file, {
      'items': _entries.values.map((e) => e.toStore()).toList(),
    });
  }

  /// Chỉ dùng trong test — đưa singleton về trạng thái chưa load, mục lịch sử
  /// rỗng để mỗi case chạy độc lập từ đĩa sạch.
  @visibleForTesting
  void resetForTest() {
    _loaded = false;
    _entries.clear();
  }
}

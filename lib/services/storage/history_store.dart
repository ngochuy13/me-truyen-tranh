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

  /// Tổng số chương truyện đang có — con số biết được ở lần hỏi nguồn gần nhất.
  final int totalChapters;

  /// Tổng số chương **lúc người dùng đọc lần gần nhất** — cái mốc để biết sau
  /// đó nguồn ra thêm bao nhiêu chương.
  ///
  /// `0` nghĩa là chưa có mốc (mục cũ từ bản trước, hoặc chưa hỏi được nguồn
  /// lần nào). Không mốc thì không bao giờ báo "chương mới": báo bừa một lần là
  /// lần sau không ai tin cái huy hiệu nữa.
  final int seenLatest;

  /// Lần gần nhất đi hỏi nguồn xem truyện dài thêm chưa — `null` là chưa hỏi.
  final DateTime? checkedAt;

  const HistoryEntry({
    required this.mangaId,
    required this.mangaTitle,
    this.coverUrl,
    required this.chapterId,
    required this.chapterTitle,
    required this.chapterIndex,
    required this.pageIndex,
    required this.lastRead,
    this.totalChapters = 0,
    this.seenLatest = 0,
    this.checkedAt,
  });

  /// Số chương vừa ra thêm kể từ lần đọc gần nhất — `0` khi chưa có mốc.
  int get freshChapters {
    if (seenLatest <= 0) return 0;
    return totalChapters <= seenLatest ? 0 : totalChapters - seenLatest;
  }

  HistoryEntry copyWith({
    int? totalChapters,
    int? seenLatest,
    DateTime? checkedAt,
  }) => HistoryEntry(
    mangaId: mangaId,
    mangaTitle: mangaTitle,
    coverUrl: coverUrl,
    chapterId: chapterId,
    chapterTitle: chapterTitle,
    chapterIndex: chapterIndex,
    pageIndex: pageIndex,
    lastRead: lastRead,
    totalChapters: totalChapters ?? this.totalChapters,
    seenLatest: seenLatest ?? this.seenLatest,
    checkedAt: checkedAt ?? this.checkedAt,
  );

  Map<String, dynamic> toStore() => {
    'mangaId': mangaId,
    'mangaTitle': mangaTitle,
    'cover': coverUrl,
    'chapterId': chapterId,
    'chapterTitle': chapterTitle,
    'chapterIndex': chapterIndex,
    'pageIndex': pageIndex,
    'lastRead': lastRead.toIso8601String(),
    'totalChapters': totalChapters,
    'seenLatest': seenLatest,
    'checkedAt': checkedAt?.toIso8601String(),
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
    totalChapters: (m['totalChapters'] as num?)?.toInt() ?? 0,
    seenLatest: (m['seenLatest'] as num?)?.toInt() ?? 0,
    checkedAt: DateTime.tryParse(m['checkedAt']?.toString() ?? ''),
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

  /// Số truyện đang có chương mới chưa xem — con số trên chấm đỏ tab Thư viện.
  int get freshCount =>
      _entries.values.where((e) => e.freshChapters > 0).length;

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
    int pageIndex, {
    int totalChapters = 0,
  }) async {
    // Đang đọc là đang nhìn thấy danh sách chương -> mốc "đã thấy" nhảy lên
    // bằng số chương hiện có, huy hiệu chương mới tắt. Không biết tổng số
    // (0) thì **giữ mốc cũ**: mất mốc là lượt soát sau phải dựng lại từ đầu và
    // im lặng mất một vòng, chương ra trong lúc đó không ai báo.
    final old = _entries[manga.id];
    final total = totalChapters > 0 ? totalChapters : (old?.totalChapters ?? 0);
    final seen = totalChapters > 0 ? totalChapters : (old?.seenLatest ?? 0);
    _entries[manga.id] = HistoryEntry(
      mangaId: manga.id,
      mangaTitle: manga.title,
      coverUrl: manga.coverUrl,
      chapterId: chapter.id,
      chapterTitle: chapter.label(chapterIndex),
      chapterIndex: chapterIndex,
      pageIndex: pageIndex,
      lastRead: DateTime.now(),
      totalChapters: total,
      seenLatest: seen,
      checkedAt: old?.checkedAt,
    );
    await _save();
    notifyListeners();
  }

  /// Các mục đáng đi hỏi nguồn xem đã ra chương mới chưa — mới đọc trước, bỏ
  /// mục vừa hỏi cách đây chưa quá [ttl].
  ///
  /// Lịch sử trải trên hàng chục nguồn khác nhau: hỏi hết mỗi lần mở tab là tự
  /// đánh sập mình. [limit] + [ttl] giữ mỗi lượt soát ở mức vài chục request
  /// cách nhau nửa tiếng.
  List<HistoryEntry> dueForCheck({
    required Duration ttl,
    int limit = 20,
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();
    final out = <HistoryEntry>[];
    for (final e in entries) {
      if (out.length >= limit) break;
      if (e.mangaId.isEmpty) continue;
      final checked = e.checkedAt;
      if (checked != null && at.difference(checked) < ttl) continue;
      out.add(e);
    }
    return out;
  }

  /// Ghi kết quả một lượt hỏi nguồn: đóng dấu giờ hỏi + cập nhật tổng số
  /// chương. Trả `true` khi truyện **vừa có thêm chương** so với mốc đã thấy.
  ///
  /// [latest] `<= 0` là hỏi hụt (nguồn lỗi, truyện bị gỡ): vẫn đóng dấu giờ để
  /// lượt sau lùi lại, nhưng không đụng số liệu — nguồn chết mà cứ hỏi lại mỗi
  /// lần mở tab thì lượt soát nào cũng phải chờ nó.
  Future<bool> noteLatest(String mangaId, int latest, {DateTime? now}) async {
    final old = _entries[mangaId];
    if (old == null) return false;
    final at = now ?? DateTime.now();
    if (latest <= 0) {
      _entries[mangaId] = old.copyWith(checkedAt: at);
      await _save();
      notifyListeners();
      return false;
    }
    // Lần đầu biết tổng số chương thì lấy làm mốc rồi im: không mốc mà báo thì
    // hoá ra báo cả những chương vốn nằm đó từ trước.
    final seen = old.seenLatest <= 0 ? latest : old.seenLatest;
    _entries[mangaId] = old.copyWith(
      totalChapters: latest,
      seenLatest: seen,
      checkedAt: at,
    );
    await _save();
    notifyListeners();
    return latest > seen;
  }

  /// Đánh dấu đã xem hết chỗ mới của một truyện — mốc "đã thấy" nhảy lên bằng
  /// tổng số chương đang biết.
  ///
  /// Gọi khi người dùng **mở truyện ra**, không đợi đọc xong chương: đã nhìn
  /// thấy danh sách chương rồi mà huy hiệu vẫn đỏ thì lần sau không ai tin nó.
  Future<void> markSeen(String mangaId) async {
    final old = _entries[mangaId];
    if (old == null || old.totalChapters <= 0) return;
    if (old.seenLatest >= old.totalChapters) return;
    _entries[mangaId] = old.copyWith(seenLatest: old.totalChapters);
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

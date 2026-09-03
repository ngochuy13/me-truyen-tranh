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

  /// Nguồn truyện mục này đến từ — để tủ "Tiếp tục đọc" hiện đúng badge nguồn.
  /// Cùng một mangaId ở hai nguồn khác nhau là hai bản ghi thật khác nhau,
  /// nên badge cho người dùng biết đang mở tiếp từ nguồn nào.
  final String? sourceId;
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

  /// Truyện đã bị giấu khỏi "Tiếp tục đọc" hay chưa.
  ///
  /// Giấu chứ không xoá: chỗ đọc dở vẫn còn nguyên, mở lại là đọc tiếp đúng
  /// trang cũ. Xoá hẳn thì máy kia còn giữ bản cũ và dựng truyện đó dậy ở vòng
  /// đồng bộ sau — dọn mãi không sạch.
  final bool hidden;

  /// Lần cuối trạng thái [hidden] đổi (millis). Là dấu để trộn giữa các máy:
  /// bên ra tay sau thắng. Ghi cả lượt *hiện lại* chứ không chỉ lượt giấu, nếu
  /// không máy kia sẽ giấu lại ở vòng đồng bộ sau.
  final int hiddenAt;

  const HistoryEntry({
    required this.mangaId,
    required this.mangaTitle,
    this.coverUrl,
    this.sourceId,
    required this.chapterId,
    required this.chapterTitle,
    required this.chapterIndex,
    required this.pageIndex,
    required this.lastRead,
    this.totalChapters = 0,
    this.seenLatest = 0,
    this.checkedAt,
    this.hidden = false,
    this.hiddenAt = 0,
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
    bool? hidden,
    int? hiddenAt,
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
    hidden: hidden ?? this.hidden,
    hiddenAt: hiddenAt ?? this.hiddenAt,
  );

  Map<String, dynamic> toStore() => {
    'mangaId': mangaId,
    'mangaTitle': mangaTitle,
    'cover': coverUrl,
    'sourceId': sourceId,
    'chapterId': chapterId,
    'chapterTitle': chapterTitle,
    'chapterIndex': chapterIndex,
    'pageIndex': pageIndex,
    'lastRead': lastRead.toIso8601String(),
    'totalChapters': totalChapters,
    'seenLatest': seenLatest,
    'checkedAt': checkedAt?.toIso8601String(),
    'hidden': hidden,
    'hiddenAt': hiddenAt,
  };

  factory HistoryEntry.fromStore(Map<String, dynamic> m) => HistoryEntry(
    mangaId: m['mangaId']?.toString() ?? '',
    mangaTitle: m['mangaTitle']?.toString() ?? '',
    coverUrl: m['cover']?.toString(),
    sourceId: m['sourceId']?.toString(),
    chapterId: m['chapterId']?.toString() ?? '',
    chapterTitle: m['chapterTitle']?.toString() ?? '',
    chapterIndex: (m['chapterIndex'] as num?)?.toInt() ?? 0,
    pageIndex: (m['pageIndex'] as num?)?.toInt() ?? 0,
    lastRead:
        DateTime.tryParse(m['lastRead']?.toString() ?? '') ?? DateTime.now(),
    totalChapters: (m['totalChapters'] as num?)?.toInt() ?? 0,
    seenLatest: (m['seenLatest'] as num?)?.toInt() ?? 0,
    checkedAt: DateTime.tryParse(m['checkedAt']?.toString() ?? ''),
    hidden: m['hidden'] == true,
    hiddenAt: (m['hiddenAt'] as num?)?.toInt() ?? 0,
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
  ///
  /// Không tính truyện đang giấu: giấu rồi mà chấm đỏ vẫn nhấp nháy vì nó thì
  /// người dùng mở tab ra chẳng thấy gì, đúng kiểu chấm đỏ nói dối.
  int get freshCount =>
      _entries.values.where((e) => !e.hidden && e.freshChapters > 0).length;

  /// Số truyện đang bị giấu khỏi "Tiếp tục đọc".
  int get hiddenCount => _entries.values.where((e) => e.hidden).length;

  /// Lịch sử đọc, mới nhất trước — **không gồm** truyện đang giấu.
  ///
  /// Lọc ngay ở kho chứ không để từng màn tự lọc: kho này là nguồn sự thật cho
  /// cả "Tiếp tục đọc", chấm đỏ lẫn lượt soát chương mới — sót một chỗ là chỗ
  /// đó lộ lại truyện đã giấu.
  List<HistoryEntry> get entries =>
      _sorted(_entries.values.where((e) => !e.hidden));

  /// Riêng các truyện đang giấu, mới nhất trước — cho nhóm "Đang ẩn N truyện".
  List<HistoryEntry> get hiddenEntries =>
      _sorted(_entries.values.where((e) => e.hidden));

  /// Cả kho kể cả truyện đã giấu — dùng cho file sao lưu: không gói cờ giấu đi
  /// theo thì máy kia không bao giờ biết mà giấu, và cứ mỗi vòng đồng bộ lại
  /// đẩy truyện đó về.
  List<HistoryEntry> get allEntries => _sorted(_entries.values);

  static List<HistoryEntry> _sorted(Iterable<HistoryEntry> src) {
    final list = src.toList();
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

  /// Trộn một mục từ file sao lưu / bản kéo về từ đồng bộ. Trả `true` khi có
  /// gì đó thực sự đổi. Không ghi đĩa — caller quyết [saveForBackup] sau khi
  /// gom đủ để chỉ lưu một lần.
  ///
  /// **Hai trục độc lập:** chỗ đọc dở đi theo `lastRead`/`pageIndex`, cờ giấu
  /// đi theo `hiddenAt`. Máy A đọc thêm mười chương còn máy B giấu truyện đó
  /// thì kết quả phải là *cả hai* — gộp chung một dấu thì lượt nào tới sau cũng
  /// xoá việc của lượt kia. Hoà dấu giấu (file của bản app cũ, chưa có dấu) thì
  /// *giấu* thắng: bên kia đã cố ý dọn danh sách, máy này chỉ là chưa nghe tin.
  bool merge(HistoryEntry incoming) {
    final local = _entries[incoming.mangaId];
    if (local == null) {
      _entries[incoming.mangaId] = incoming;
      return true;
    }
    final takeIncoming =
        incoming.lastRead.isAfter(local.lastRead) ||
        incoming.pageIndex > local.pageIndex;
    final hidden = incoming.hiddenAt > local.hiddenAt
        ? incoming.hidden
        : incoming.hiddenAt < local.hiddenAt
        ? local.hidden
        : local.hidden || incoming.hidden;
    final hiddenAt = incoming.hiddenAt > local.hiddenAt
        ? incoming.hiddenAt
        : local.hiddenAt;
    if (!takeIncoming && hidden == local.hidden && hiddenAt == local.hiddenAt) {
      return false;
    }
    _entries[incoming.mangaId] = (takeIncoming ? incoming : local).copyWith(
      hidden: hidden,
      hiddenAt: hiddenAt,
    );
    return true;
  }

  /// Ghi đĩa mà không tự báo listener — cho luồng trộn sao lưu gom nhiều mục
  /// rồi lưu một lần rồi báo qua [notifyDataChanged].
  Future<void> saveForBackup() => _save();

  /// Báo listener cho cả nhóm thay đổi (trộn sao lưu) — công khai vì
  /// `notifyListeners` bản thân nó protected.
  void notifyDataChanged() => notifyListeners();

  /// Ghi nhận đang đọc [chapter] của [manga] ở trang [pageIndex].
  ///
  /// [sourceId] là nguồn truyện đang đọc (id của [MangaSource]) — mỗi truyện
  /// ở hai nguồn khác nhau là hai mục lịch sử khác nhau. Cung cấp để tủ
  /// "Tiếp tục đọc" hiện đúng badge trên đúng nguồn.
  Future<void> record(
    Manga manga,
    Chapter chapter,
    int chapterIndex,
    int pageIndex, {
    String? sourceId,
    int totalChapters = 0,
  }) async {
    // Đang đọc là đang nhìn thấy danh sách chương -> mốc "đã thấy" nhảy lên
    // bằng số chương hiện có, huy hiệu chương mới tắt. Không biết tổng số
    // (0) thì **giữ mốc cũ**: mất mốc là lượt soát sau phải dựng lại từ đầu và
    // im lặng mất một vòng, chương ra trong lúc đó không ai báo.
    final old = _entries[manga.id];
    final total = totalChapters > 0 ? totalChapters : (old?.totalChapters ?? 0);
    final seen = totalChapters > 0 ? totalChapters : (old?.seenLatest ?? 0);
    // Đọc lại một truyện đã giấu là tự nó hiện lại: đang đọc mà "Tiếp tục đọc"
    // không có nó thì lần mở app sau người dùng mất dấu. Dấu vẫn phải tiến,
    // không thì máy kia giấu lại ở vòng đồng bộ sau.
    final hiddenAt = old == null
        ? 0
        : (old.hidden ? _nextStamp(old.hiddenAt) : old.hiddenAt);
    _entries[manga.id] = HistoryEntry(
      mangaId: manga.id,
      mangaTitle: manga.title,
      coverUrl: manga.coverUrl,
      sourceId: sourceId,
      chapterId: chapter.id,
      chapterTitle: chapter.label(chapterIndex),
      chapterIndex: chapterIndex,
      pageIndex: pageIndex,
      lastRead: DateTime.now(),
      totalChapters: total,
      seenLatest: seen,
      checkedAt: old?.checkedAt,
      hiddenAt: hiddenAt,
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

  /// Giấu / hiện lại một truyện trong "Tiếp tục đọc".
  ///
  /// Thay cho xoá hẳn: xoá chỉ dọn được kho của **máy này**, còn máy kia vẫn
  /// giữ bản cũ và dựng truyện đó dậy ở vòng đồng bộ sau. Giấu thì mang theo
  /// dấu thời gian nên nó nằm yên trên mọi máy — mà chỗ đọc dở cũng còn nguyên,
  /// đổi ý là đọc tiếp đúng trang cũ.
  ///
  /// Trả về `false` khi không có gì đổi (truyện không có trong kho, hoặc đã ở
  /// đúng trạng thái đó).
  Future<bool> setHidden(String mangaId, bool hidden) async {
    final old = _entries[mangaId];
    if (old == null || old.hidden == hidden) return false;
    _entries[mangaId] = old.copyWith(
      hidden: hidden,
      hiddenAt: _nextStamp(old.hiddenAt),
    );
    await _save();
    notifyListeners();
    return true;
  }

  /// Dấu mới cho một lượt đổi trạng thái giấu — **luôn tiến**.
  ///
  /// Bấm ẩn rồi bấm hiện lại trong cùng một mili-giây (hoặc đồng hồ máy chạy
  /// lùi) mà hai dấu bằng nhau thì luật hoà "giấu thắng" sẽ nuốt mất lượt hiện
  /// lại.
  static int _nextStamp(int previous) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return now > previous ? now : previous + 1;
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

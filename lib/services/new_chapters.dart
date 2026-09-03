import 'dart:async';

import 'storage/history_store.dart';

/// Hỏi nguồn xem truyện [mangaId] hiện có bao nhiêu chương.
///
/// Trả `0` khi không biết — nguồn lỗi, truyện bị gỡ, hoặc nguồn không cho danh
/// sách chương. Người gọi nuốt lỗi, không ném ra ngoài.
typedef ChapterCountProbe = Future<int> Function(String mangaId);

/// Đi soát mục "Tiếp tục đọc" xem truyện nào vừa ra chương mới.
///
/// App biết người dùng đọc tới đâu nhưng không bao giờ tự biết truyện đã dài
/// thêm — phải đi hỏi lại nguồn. Lượt soát vì thế là hàng chục request tới
/// hàng chục site khác nhau, nên nó bị siết ba tầng: [ttl] (mỗi truyện nửa
/// tiếng mới hỏi lại), [limit] (mỗi lượt tối đa bằng này truyện) và
/// [concurrency] (bằng này request cùng lúc). Chạy ngầm, hỏng thì im lặng —
/// không soát được không phải là lỗi đáng chặn màn hình.
class NewChapterChecker {
  NewChapterChecker({
    required this._store,
    required this._probe,
    this.ttl = const Duration(minutes: 30),
    this.limit = 20,
    this.concurrency = 3,
    this.timeout = const Duration(seconds: 8),
  });

  final HistoryStore _store;
  final ChapterCountProbe _probe;

  /// Một truyện đã hỏi rồi thì nghỉ chừng này mới hỏi lại.
  final Duration ttl;

  /// Số truyện tối đa của một lượt soát.
  final int limit;

  /// Số request chạy song song.
  final int concurrency;

  /// Hạn chờ mỗi request. Nguồn treo không được phép giữ cả lượt soát.
  final Duration timeout;

  bool _running = false;

  /// Đang có một lượt soát chạy dở hay không — mở đi mở lại tab không đẻ ra
  /// nhiều lượt chồng nhau.
  bool get running => _running;

  /// Chạy một lượt soát. Trả về **số truyện vừa có thêm chương**.
  Future<int> run({DateTime? now}) async {
    if (_running) return 0;
    final due = _store.dueForCheck(ttl: ttl, limit: limit, now: now);
    if (due.isEmpty) return 0;

    _running = true;
    try {
      // Hỏi song song, ghi tuần tự: mỗi lượt ghi là ghi lại nguyên cả file lịch
      // sử, để hai worker cùng ghi thì bản của đứa này đè mất bản của đứa kia.
      final results = <({String mangaId, int latest})>[];
      final queue = List.of(due);
      Future<void> worker() async {
        while (queue.isNotEmpty) {
          final e = queue.removeAt(0);
          var latest = 0;
          try {
            latest = await _probe(e.mangaId).timeout(timeout);
          } catch (_) {
            latest = 0; // hỏi hụt: vẫn đóng dấu giờ để lượt sau lùi lại
          }
          results.add((mangaId: e.mangaId, latest: latest));
        }
      }

      await Future.wait([
        for (var i = 0; i < concurrency && i < due.length; i++) worker(),
      ]);

      var fresh = 0;
      for (final r in results) {
        if (await _store.noteLatest(r.mangaId, r.latest, now: now)) fresh++;
      }
      return fresh;
    } finally {
      _running = false;
    }
  }
}

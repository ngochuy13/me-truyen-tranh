import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../source/image_headers.dart';
import '../storage/persist.dart';
import 'download_models.dart';
import 'download_network.dart';

export 'download_models.dart';
export 'download_network.dart';

/// Quản lý tải chương về local + đọc offline.
/// - Ảnh lưu tại `documents/manga/<mangaId>/<chapterId>/<i>.jpg`.
/// - Danh sách chương đã tải lưu trong manifest JSON.
class DownloadManager extends ChangeNotifier {
  DownloadManager._();
  static final DownloadManager instance = DownloadManager._();

  static const String _manifestFile = 'downloads';
  http.Client _client = http.Client();

  /// Tiêm client để test retry bằng MockClient (chỉ dùng trong test).
  @visibleForTesting
  set httpClient(http.Client client) => _client = client;

  final Map<String, DownloadTask> _tasks = {};

  /// Các chương đã tải xong: key -> số trang.
  Map<String, int> _manifest = {};

  /// Metadata chương đã tải: key -> {manga, chapter}.
  final Map<String, Map<String, String>> _meta = {};

  bool _processing = false;

  /// Khoảng cách tối thiểu giữa hai lần `notifyListeners()` trong lúc tải.
  /// Nhiều trang xong trong cùng nhịp (4 worker song song) mà notify từng
  /// trang thì DownloadsPage rebuild nguyên list mỗi page → UI giật. Rót
  /// ~120ms/lần vẫn đủ mượt cho thanh tiến độ, đỡ tốn rebuild.
  static const Duration _notifyInterval = Duration(milliseconds: 120);
  DateTime? _lastNotify;

  /// `notifyListeners()` dồn nén: bỏ qua nếu lần gọi gần nhất chưa đủ [nhịp]
  /// [_notifyInterval]. `finally` của `_downloadTask` luôn gọi thẳng
  /// `notifyListeners()` nên trạng thái cuối (done/error/cancel) vẫn được đẩy
  /// đủ — chỗ này chỉ nén các cập nhật tiến độ giữa chừng.
  void _notifyThrottled() {
    final now = DateTime.now();
    if (_lastNotify == null ||
        now.difference(_lastNotify!) >= _notifyInterval) {
      _lastNotify = now;
      notifyListeners();
    }
  }

  /// Các task đã bị user xoá giữa chừng — worker đang tải dở phải dừng lại
  /// (B4). Xoá khỏi đây sau khi `_downloadTask` kết thúc để không tích trữ.
  final Set<String> _cancelled = {};

  List<DownloadTask> get tasks {
    final list = _tasks.values.toList();
    list.sort((a, b) => a.mangaTitle.compareTo(b.mangaTitle));
    return list;
  }

  /// Số chương **đã tải xong** đang có trên đĩa (manifest).
  ///
  /// Không dùng `tasks.length`: `_tasks` là hàng đợi công việc trong phiên —
  /// chương tải xong vẫn nằm đó suốt phiên (Downloads giữ để hiển thị), nên
  /// đếm theo nó là màn Cài đặt kẹt số "đang tải + đã tải" cộng dồn.
  int get installedCount => _manifest.length;

  Future<void> init() async {
    final raw = await PersistFile.readMap(_manifestFile);
    _manifest = (raw['items'] as Map? ?? {}).map(
      (k, v) => MapEntry('$k', (v as num).toInt()),
    );
    final metas = raw['meta'] as Map? ?? {};
    _meta.clear();
    for (final e in metas.entries) {
      final m = e.value;
      if (m is Map) {
        _meta['${e.key}'] = {
          'manga': m['manga']?.toString() ?? '',
          'chapter': m['chapter']?.toString() ?? '',
        };
      }
    }
    // Dựng task "đã tải" từ manifest để Tải xuống còn thấy chương sau restart
    // (UX-dl-02); không gắn _pending nên worker không tải lại.
    _tasks.clear();
    final doneTasks = _manifest.keys.map((key) {
      final parts = _splitKey(key);
      if (parts == null) return null;
      final meta = _meta[key] ?? const <String, String>{};
      final total = _manifest[key] ?? 0;
      return DownloadTask(
        mangaId: parts.$1,
        chapterId: parts.$2,
        total: total,
        status: DownloadStatus.done,
        progress: total,
        mangaTitle: meta['manga'] ?? parts.$1,
        chapterTitle: meta['chapter'] ?? parts.$2,
      );
    }).whereType<DownloadTask>();
    for (final t in doneTasks) {
      _tasks[t.key] = t;
    }
  }

  // ------------------------------------------------------------- helpers

  String _taskKey(String mangaId, String chapterId) => '$mangaId:$chapterId';

  /// Tách `mangaId:chapterId`; null nếu key hỏng (manifest cũ/ghi lỗi).
  (String, String)? _splitKey(String key) {
    final parts = key.split(':');
    return parts.length == 2 ? (parts[0], parts[1]) : null;
  }

  bool isDownloaded(String mangaId, String chapterId) =>
      _manifest.containsKey(_taskKey(mangaId, chapterId));

  /// Đường dẫn local của các trang chương đã tải (thứ tự đúng).
  Future<List<String>> localPages(String mangaId, String chapterId) async {
    final dir = await _chapterDir(mangaId, chapterId, create: false);
    if (!await dir.exists()) return const [];
    final files = dir.listSync().whereType<File>().map((e) => e.path).toList();
    files.sort(_byTrailingNumber);
    return files;
  }

  /// So sánh theo số thứ tự trong tên file (`0.jpg`, `1.jpg`, …). Tách bằng
  /// cả `/` lẫn `\\` — trên Windows `File.path` dùng dấu ngược, cắt mỗi `/`
  /// là mọi trang cùng ra 0 và thứ tự đọc loạn.
  int _byTrailingNumber(String a, String b) {
    int num(String p) =>
        int.tryParse(p.split(RegExp(r'[/\\]')).last.split('.').first) ?? 0;
    return num(a).compareTo(num(b));
  }

  Future<Directory> _chapterDir(
    String mangaId,
    String chapterId, {
    required bool create,
  }) async {
    final root = await PersistFile.mangaRoot();
    final dir = Directory('${root.path}/$mangaId/$chapterId');
    if (create && !await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  // ------------------------------------------------------------- enqueue

  /// Thêm chương vào hàng đợi (bỏ qua nếu đã tải hoặc đang có).
  Future<void> enqueue({
    required Manga manga,
    required Chapter chapter,
    required List<String> pages,
  }) async {
    final key = _taskKey(manga.id, chapter.id);
    if (_manifest.containsKey(key)) return;
    if (_tasks.containsKey(key)) return;

    final task = DownloadTask(
      mangaId: manga.id,
      mangaTitle: manga.title,
      coverUrl: manga.coverUrl,
      chapterId: chapter.id,
      chapterTitle: chapter.display,
      total: pages.length,
      // Chốt referer của nguồn đang chọn (F5): tải sau này đừng đọc lại giá
      // trị toàn cục — đổi nguồn giữa chừng sẽ làm ảnh còn lại 403.
      referer: ImageHeaders.instance.referer.value,
    );
    // Gắn danh sách trang vào task để xử lý trong loop.
    _pending[task.key] = pages;
    _tasks[task.key] = task;
    notifyListeners();
    _processLoop();
  }

  final Map<String, List<String>> _pending = {};

  Future<void> _processLoop() async {
    if (_processing) return;
    _processing = true;
    try {
      while (true) {
        DownloadTask? next;
        for (final t in _tasks.values) {
          if (t.status == DownloadStatus.queued) {
            next = t;
            break;
          }
        }
        if (next == null) break;
        await _downloadTask(next);
      }
    } finally {
      _processing = false;
    }
  }

  Future<void> _downloadTask(DownloadTask task) async {
    final pages = _pending[task.key] ?? const [];
    task.status = DownloadStatus.downloading;
    task.progress = 0;
    notifyListeners();
    try {
      final dir = await _chapterDir(task.mangaId, task.chapterId, create: true);
      await downloadPages(
        pages,
        dir.path,
        onPage: (done) {
          if (_cancelled.contains(task.key)) return;
          task.progress = done;
          _notifyThrottled();
        },
        shouldCancel: () => _cancelled.contains(task.key),
        download: (url, file) =>
            downloadToFile(url, file, referer: task.referer),
      );
      if (_cancelled.contains(task.key)) return;
      task.status = DownloadStatus.done;
      task.error = null;
      _manifest[task.key] = pages.length;
      _meta[task.key] = {
        'manga': task.mangaTitle,
        'chapter': task.chapterTitle,
      };
      await _saveManifest();
    } catch (e) {
      task.status = DownloadStatus.error;
      task.error = e.toString();
    } finally {
      _cancelled.remove(task.key);
      _pending.remove(task.key);
      notifyListeners();
    }
  }

  /// Tải 1 ảnh xuống [file], retry lỗi mạng thoáng qua (R1) — xem
  /// [retryDownload]. Chỉ ghi file khi đã có body 200 hợp lệ.
  ///
  /// [referer] là referer nguồn đã chốt cho task (F5) — thắng giá trị toàn cục,
  /// nên đổi nguồn giữa chừng không làm ảnh còn lại 403.
  @visibleForTesting
  Future<void> downloadToFile(String url, File file, {String? referer}) async {
    final bytes = await retryDownload<List<int>>(() async {
      final res = await _client.get(
        Uri.parse(url),
        headers: downloadImageHeaders(referer: referer),
      );
      if (res.statusCode != 200) {
        throw HttpStatusException(res.statusCode, url);
      }
      return res.bodyBytes;
    });
    await file.writeAsBytes(bytes, flush: true);
  }

  /// Xếp lại một chương đã lỗi vào hàng đợi.
  ///
  /// `_pending` bị xoá ngay khi task kết thúc (xong hay lỗi đều thế), nên không
  /// thể thử lại bằng dữ liệu cũ — caller phải lấy lại danh sách trang rồi đưa
  /// vào đây. Task được dựng mới vì `total` là final mà số trang có thể đã đổi
  /// giữa hai lần lấy.
  Future<void> retry(
    String mangaId,
    String chapterId,
    List<String> pages,
  ) async {
    final key = _taskKey(mangaId, chapterId);
    final old = _tasks[key];
    if (old == null || pages.isEmpty) return;
    _tasks[key] = DownloadTask(
      mangaId: old.mangaId,
      mangaTitle: old.mangaTitle,
      coverUrl: old.coverUrl,
      chapterId: old.chapterId,
      chapterTitle: old.chapterTitle,
      total: pages.length,
      referer: old.referer,
    );
    _pending[key] = pages;
    notifyListeners();
    _processLoop();
  }

  /// Bỏ các mục **đã tải xong** khỏi hàng đợi hiển thị. Trả về số mục đã bỏ.
  ///
  /// Không đụng tới file hay manifest: chương vẫn đọc ngoại tuyến được, chỉ là
  /// thôi chiếm chỗ trong màn Tải xuống. Tải một bộ 200 chương xong mà danh
  /// sách vẫn dài 200 dòng thì chương đang tải thật lẫn đâu mất.
  int clearFinished() {
    final done = _tasks.values
        .where((t) => t.status == DownloadStatus.done)
        .map((t) => t.key)
        .toList();
    for (final key in done) {
      _tasks.remove(key);
    }
    if (done.isNotEmpty) notifyListeners();
    return done.length;
  }

  Future<void> remove(String mangaId, String chapterId) async {
    final key = _taskKey(mangaId, chapterId);
    // Báo worker đang tải dở dừng lại ngay trước khi xoá dữ liệu, kẻo
    // `_downloadTask` đang chạy tiếp tục ghi file vào một dir vừa bị xoá.
    _cancelled.add(key);
    _tasks.remove(key);
    _pending.remove(key);
    _manifest.remove(key);
    final dir = await _chapterDir(mangaId, chapterId, create: false);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
    await _saveManifest();
    notifyListeners();
  }

  // ------------------------------------------------------------- dọn dẹp

  /// Bỏ khỏi manifest những chương mà file không còn trên đĩa.
  ///
  /// Hay gặp sau khi đổi thư mục lưu, hoặc xoá file bằng Finder: manifest vẫn
  /// bảo "đã tải" nên màn Chi tiết tick xanh, bấm vào lại không có ảnh. Trả về
  /// số mục đã dọn.
  Future<int> pruneMissing() async {
    final gone = <String>[];
    for (final key in _manifest.keys.toList()) {
      final parts = _splitKey(key);
      if (parts == null) {
        gone.add(key);
        continue;
      }
      final pages = await localPages(parts.$1, parts.$2);
      if (pages.isEmpty) gone.add(key);
    }
    if (gone.isEmpty) return 0;
    for (final key in gone) {
      _manifest.remove(key);
      _meta.remove(key);
      _tasks.remove(key);
    }
    await _saveManifest();
    notifyListeners();
    return gone.length;
  }

  /// Xoá mọi chương đã tải (file + manifest). Trả về số chương đã xoá.
  ///
  /// Chỉ đụng vào những thư mục chương **có trong manifest** — không quét rồi
  /// xoá sạch thư mục gốc, vì người dùng có thể đã trỏ nó vào một thư mục có
  /// sẵn đồ của họ.
  Future<int> deleteAllDownloads() async {
    final keys = _manifest.keys.toList();
    // Dừng mọi worker đang tải trước khi xoá, kẻo nó ghi lại file vào thư mục
    // vừa bị xoá và để lại rác không có trong manifest.
    _cancelled.addAll(_tasks.keys);
    for (final key in keys) {
      final parts = _splitKey(key);
      if (parts == null) continue;
      final dir = await _chapterDir(parts.$1, parts.$2, create: false);
      if (await dir.exists()) await dir.delete(recursive: true);
    }
    _manifest.clear();
    _meta.clear();
    _tasks.clear();
    _pending.clear();
    await _saveManifest();
    await _removeEmptyMangaDirs();
    notifyListeners();
    return keys.length;
  }

  /// Xoá các thư mục truyện rỗng còn sót sau khi xoá hết chương bên trong.
  Future<void> _removeEmptyMangaDirs() async {
    final root = await PersistFile.mangaRoot();
    await for (final entry in root.list()) {
      if (entry is! Directory) continue;
      if (await entry.list().isEmpty) await entry.delete();
    }
  }

  Future<void> _saveManifest() async {
    await PersistFile.writeMap(_manifestFile, {
      'items': _manifest.map((k, v) => MapEntry(k, v)),
      'meta': _meta.map((k, v) => MapEntry(k, v)),
    });
  }

  /// Danh sách chương đã tải, kèm thông tin để hiển thị/đóng gói.
  Future<List<DownloadedChapter>> downloadedChapters() async {
    final result = <DownloadedChapter>[];
    for (final key in _manifest.keys) {
      final parts = _splitKey(key);
      if (parts == null) continue;
      final (mangaId, chapterId) = parts;
      final meta = _meta[key] ?? const <String, String>{};
      final pages = await localPages(mangaId, chapterId);
      if (pages.isEmpty) continue;
      result.add(
        DownloadedChapter(
          mangaId: mangaId,
          chapterId: chapterId,
          mangaTitle: meta['manga'] ?? mangaId,
          chapterTitle: meta['chapter'] ?? chapterId,
          pageCount: pages.length,
          pages: pages,
        ),
      );
    }
    result.sort((a, b) => a.mangaTitle.compareTo(b.mangaTitle));
    return result;
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}

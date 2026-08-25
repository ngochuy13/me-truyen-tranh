import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../source/image_headers.dart';
import '../storage/persist.dart';

enum DownloadStatus { queued, downloading, done, error }

/// Một chương đã tải về máy (đủ ảnh), dùng cho "Đọc offline" & "Đóng gói".
class DownloadedChapter {
  final String mangaId;
  final String chapterId;
  final String mangaTitle;
  final String chapterTitle;
  final int pageCount;
  final List<String> pages;

  const DownloadedChapter({
    required this.mangaId,
    required this.chapterId,
    required this.mangaTitle,
    required this.chapterTitle,
    required this.pageCount,
    required this.pages,
  });
}

/// Một chương trong hàng đợi tải.
class DownloadTask {
  final String mangaId;
  final String mangaTitle;
  final String? coverUrl;
  final String chapterId;
  final String chapterTitle;
  final int total;

  DownloadStatus status;
  int progress;
  String? error;

  DownloadTask({
    required this.mangaId,
    required this.mangaTitle,
    this.coverUrl,
    required this.chapterId,
    required this.chapterTitle,
    required this.total,
    this.status = DownloadStatus.queued,
    this.progress = 0,
    this.error,
  });

  String get key => '$mangaId:$chapterId';
}

/// Quản lý tải chương về local + đọc offline.
/// - Ảnh lưu tại `documents/manga/<mangaId>/<chapterId>/<i>.jpg`.
/// - Danh sách chương đã tải lưu trong manifest JSON.
class DownloadManager extends ChangeNotifier {
  DownloadManager._();
  static final DownloadManager instance = DownloadManager._();

  static const String _manifestFile = 'downloads';
  final http.Client _client = http.Client();
  final Map<String, DownloadTask> _tasks = {};

  /// Các chương đã tải xong: key -> số trang.
  Map<String, int> _manifest = {};

  /// Metadata chương đã tải: key -> {manga, chapter}.
  final Map<String, Map<String, String>> _meta = {};

  bool _processing = false;

  /// Các task đã bị user xoá giữa chừng — worker đang tải dở phải dừng lại
  /// (B4). Xoá khỏi đây sau khi `_downloadTask` kết thúc để không tích trữ.
  final Set<String> _cancelled = {};

  List<DownloadTask> get tasks {
    final list = _tasks.values.toList();
    list.sort((a, b) => a.mangaTitle.compareTo(b.mangaTitle));
    return list;
  }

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
          notifyListeners();
        },
        shouldCancel: () => _cancelled.contains(task.key),
        download: _downloadToFile,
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

  Future<void> _downloadToFile(String url, File file) async {
    final res = await _client.get(
      Uri.parse(url),
      headers: downloadImageHeaders(),
    );
    if (res.statusCode != 200) {
      throw Exception('Lỗi tải ảnh ${res.statusCode}: $url');
    }
    await file.writeAsBytes(res.bodyBytes, flush: true);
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

/// Tải song song tối đa [downloadConcurrency] ảnh cùng lúc vào [dirPath],
/// gọi [onPage] với **số trang đã xong** sau mỗi trang.
///
/// Báo theo chỉ số trang thì sai: 4 worker chạy lệch nhau nên trang 5 xong
/// trước trang 2 và thanh tiến độ nhảy tới rồi giật lùi. [shouldCancel] được
/// kiểm tra giữa các trang — khi user xoá task (B4) thì worker dừng thật
/// thay vì tải nốt phần còn lại. [download] tách ra để test được pool mà
/// không cần mạng thật (giống cách `downloadImageHeaders` được test).
@visibleForTesting
int downloadConcurrency = 4;

@visibleForTesting
Future<void> downloadPages(
  List<String> urls,
  String dirPath, {
  required void Function(int done) onPage,
  required bool Function() shouldCancel,
  required Future<void> Function(String url, File file) download,
}) async {
  var next = 0;
  var done = 0;
  Future<void> worker() async {
    while (true) {
      if (shouldCancel()) return;
      final i = next++;
      if (i >= urls.length) return;
      final file = File('$dirPath/$i.jpg');
      if (!await file.exists()) {
        await download(urls[i], file);
      }
      if (shouldCancel()) return;
      onPage(++done);
    }
  }

  await Future.wait([for (var w = 0; w < downloadConcurrency; w++) worker()]);
}

/// Header tải ảnh cho download — một số CDN chặn hotlink nên bắt buộc gửi
/// `Referer` đúng nguồn (giống reader/cover, đọc từ [ImageHeaders]). Tách hàm
/// thuần để test được — vùng download trước giờ không có test.
Map<String, String> downloadImageHeaders() {
  final r = ImageHeaders.instance.referer.value;
  return r == null ? const {} : {'Referer': r};
}

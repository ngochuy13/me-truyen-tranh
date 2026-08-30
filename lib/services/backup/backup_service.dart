import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/manga.dart';
import '../source/manga_source.dart';
import '../storage/history_store.dart';
import '../storage/library_store.dart';
import '../storage/search_history_store.dart';
import '../theme_store.dart';

/// Sao lưu / khôi phục dữ liệu đọc bằng **một file JSON** (port `BackupService`
/// của me-truyen-chu sang hệ store của tranh).
///
/// Đây là đường đồng bộ không cần máy chủ: xuất ở máy này, bưng file qua bất kỳ
/// đâu (Zalo, Drive, USB), nhập ở máy kia. Nhập là **trộn** chứ không đè — mỗi
/// truyện giữ bản đọc xa nhất theo dấu thời gian — nên nhập qua nhập lại, hay
/// nhập chéo hai chiều, đều không mất tiến độ.
///
/// Cố ý **không nén**: JSON thô đọc bằng Notepad là soi được — đúng cái cần khi
/// file sao lưu có vấn đề.
///
/// Nội dung gói theo:
/// - `readings` — lịch sử đọc (tủ "Đang đọc" + chỗ đọc dở từng truyện,
///   kèm bìa/tên → khỏi gọi mạng lại) — chính là `HistoryStore`.
/// - `library`  — tủ truyện đã follow (LibraryStore).
/// - `settings` — theme, lịch sử tìm kiếm, nguồn đang chọn, danh sách nguồn đã
///   giấu (phần duy nhất trong `settings` được **trộn** kể cả khi không phục hồi
///   cài đặt — xem [import]).
///
/// Cố ý **bỏ ra ngoài**: file ảnh chương đã tải (nặng, tải lại được).
class BackupService {
  /// Dấu nhận dạng file — nhập nhầm file JSON của app khác thì báo ngay.
  static const String appTag = 'metruyen_tranh.backup';

  /// Số hiệu định dạng. Tăng khi hình dạng dữ liệu đổi kiểu không đọc ngược
  /// được; app từ chối file có số hiệu **lớn hơn** số nó biết.
  static const int formatVersion = 1;

  /// Tên file gợi ý, có ngày để nhiều bản sao lưu không đè nhau.
  static String fileNameFor(DateTime now) {
    String two(int v) => v.toString().padLeft(2, '0');
    return 'metruyen-backup-'
        '${now.year}${two(now.month)}${two(now.day)}-'
        '${two(now.hour)}${two(now.minute)}.json';
  }

  // ---------------- Xuất ----------------

  /// Gói toàn bộ dữ liệu đọc + tuỳ chọn thành map JSON.
  Future<Map<String, dynamic>> export() async {
    final history = HistoryStore.instance;
    final library = LibraryStore.instance;
    return {
      'app': appTag,
      'version': formatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'readings': history.entries.map((e) => e.toStore()).toList(),
      'library': library.items.map((m) => m.toStore()).toList(),
      'settings': await _exportSettings(),
    };
  }

  /// Nội dung file sao lưu (JSON thụt lề 2 — người đọc được).
  Future<String> exportJson() async =>
      const JsonEncoder.withIndent('  ').convert(await export());

  // ---------------- Nhập ----------------

  /// Giải mã + kiểm tra nội dung file. Ném [BackupFormatException] với lời giải
  /// thích bằng tiếng Việt nếu file không dùng được — nơi gọi hiện thẳng ra
  /// snackbar, khỏi phải tự đoán lỗi.
  static Map<String, dynamic> decode(String text) {
    final Object? parsed;
    try {
      parsed = jsonDecode(text);
    } on FormatException {
      throw const BackupFormatException('File không phải JSON hợp lệ.');
    }
    if (parsed is! Map) {
      throw const BackupFormatException('File sao lưu sai cấu trúc.');
    }
    final data = parsed.map((k, v) => MapEntry('$k', v));
    final typed = _stringKeyed(data);
    if (_text(typed['app']) != appTag) {
      throw const BackupFormatException(
        'Đây không phải file sao lưu của app này.',
      );
    }
    final version = (data['version'] as num?)?.toInt() ?? 0;
    if (version > formatVersion) {
      throw BackupFormatException(
        'File tạo bởi bản app mới hơn (định dạng v$version). '
        'Cập nhật app rồi nhập lại.',
      );
    }
    return data;
  }

  /// Trộn [data] vào dữ liệu của máy này.
  ///
  /// Tủ truyện và chỗ đọc dở luôn được trộn (an toàn — chỉ tiến, không lùi).
  /// Tuỳ chọn thì phải xin phép qua [restoreSettings] vì nó **đè**: cỡ chữ hợp
  /// máy này chưa chắc hợp máy kia.
  Future<BackupReport> import(
    Map<String, dynamic> data, {
    bool restoreSettings = false,
  }) async {
    var readings = 0;
    final rawReadings = data['readings'];
    if (rawReadings is List) {
      readings = await _mergeReadings(rawReadings);
    }

    var library = 0;
    final rawLibrary = data['library'];
    if (rawLibrary is List) {
      library = await _mergeLibrary(rawLibrary);
    }

    var settingsRestored = false;
    var hiddenSources = 0;
    final rawSettings = data['settings'];
    if (restoreSettings && rawSettings is Map) {
      await _restoreSettings(
        _stringKeyed(rawSettings.cast<dynamic, dynamic>()),
      );
      settingsRestored = true;
    } else if (rawSettings is Map) {
      // Nguồn đã giấu đi cả đường đồng bộ, không chờ ai bấm "phục hồi cài đặt":
      // site chết là chết ở mọi máy, còn theme hay nguồn đang dùng thì mỗi máy
      // một khác. Trộn theo dấu thời gian từng nguồn nên bỏ giấu ở máy này
      // không bị máy kia giấu lại ở vòng sau.
      hiddenSources = await HiddenSourceStore.merge(
        _stringKeyed(rawSettings.cast<dynamic, dynamic>()),
      );
    }

    return BackupReport(
      readings: readings,
      library: library,
      settingsRestored: settingsRestored,
      hiddenSources: hiddenSources,
    );
  }

  // ---------------- merge dữ liệu ----------------

  /// Trộn lịch sử đọc: mỗi truyện giữ bản đọc **xa nhất** theo `lastRead`.
  /// Trả số mục được thêm mới hoặc đẩy tiến độ lên.
  Future<int> _mergeReadings(List<dynamic> raw) async {
    final store = HistoryStore.instance;
    var changed = 0;
    for (final e in raw) {
      if (e is! Map) continue;
      final m = e.map((k, v) => MapEntry('$k', v));
      final entry = HistoryEntry.fromStore(m);
      if (entry.mangaId.isEmpty) continue;
      final existing = store.byId(entry.mangaId);
      if (existing == null ||
          entry.lastRead.isAfter(existing.lastRead) ||
          entry.pageIndex > existing.pageIndex) {
        store.merge(entry);
        changed++;
      }
    }
    if (changed > 0) {
      await store.saveForBackup();
      store.notifyDataChanged();
    }
    return changed;
  }

  /// Trộn tủ truyện: thêm truyện chưa có trong tủ máy này (không đè).
  Future<int> _mergeLibrary(List<dynamic> raw) async {
    final store = LibraryStore.instance;
    var added = 0;
    for (final e in raw) {
      if (e is! Map) continue;
      final m = Manga.fromStore(e.map((k, v) => MapEntry('$k', v)));
      if (m.id.isEmpty || store.isFollowed(m.id)) continue;
      store.add(m);
      added++;
    }
    if (added > 0) {
      await store.saveForBackup();
      store.notifyDataChanged();
    }
    return added;
  }

  // ---------------- settings ----------------

  Future<Map<String, dynamic>> _exportSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'theme': prefs.getString('theme_mode'),
      'searchHistory': await SearchHistoryStore.instance.history,
      'source': await SourceStore.read(),
      'hiddenSources': (await HiddenSourceStore.read()).toList()..sort(),
      'hiddenSourcesAt': await HiddenSourceStore.readStamps(),
    };
  }

  /// Ghi đè cài đặt bằng bản trong file. Khoá nào thiếu thì giữ nguyên — file
  /// của bản app cũ vẫn dùng được.
  Future<void> _restoreSettings(Map<String, dynamic> data) async {
    final theme = _text(data['theme']);
    if (theme.isNotEmpty) {
      await ThemeStore.instance.setMode(_themeFromName(theme));
    }

    final history = data['searchHistory'];
    if (history is List) {
      await SearchHistoryStore.instance.replaceAll(
        history.map((e) => e.toString().trim()).where((e) => e.isNotEmpty),
      );
    }

    // Đây là nhánh **đè**: lấy nguyên danh sách giấu trong file, kèm dấu thời
    // gian của file để vòng đồng bộ sau không lôi lại thứ vừa bị đè.
    final rawHidden = data['hiddenSources'];
    if (rawHidden is List) {
      final ids = rawHidden
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toSet();
      final rawAt = data['hiddenSourcesAt'];
      final now = DateTime.now().millisecondsSinceEpoch;
      final stamps = await HiddenSourceStore.readStamps();
      await HiddenSourceStore.write(ids);
      await HiddenSourceStore.writeStamps({
        for (final id in {...ids, ...stamps.keys})
          id: rawAt is Map && _stamp(rawAt[id]) > 0 ? _stamp(rawAt[id]) : now,
      });
    }

    // Nguồn để cuối: đổi nguồn là thứ nặng đô nhất.
    final sourceId = _text(data['source']);
    if (sourceId.isNotEmpty && SourceRegistry.byId(sourceId).id == sourceId) {
      await SourceStore.write(sourceId);
    }
  }

  static String _text(Object? v) => v?.toString() ?? '';

  static int _stamp(Object? v) => switch (v) {
    final int v => v,
    final num v => v.toInt(),
    final String v => int.tryParse(v) ?? 0,
    _ => 0,
  };

  static ThemeMode _themeFromName(String name) => switch (name) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  /// Ép map lồng về `Map<String, dynamic>` — jsonDecode trả `Map<dynamic, ...>`
  /// và `Map.map` chỉ cho `Map<String, dynamic>`, nên phải cast từng cấp.
  static Map<String, dynamic> _stringKeyed(Map<dynamic, dynamic> m) => m.map(
    (k, v) =>
        MapEntry('$k', v is Map ? _stringKeyed(v.cast<dynamic, dynamic>()) : v),
  );
}

/// Kết quả một lượt nhập — để báo cho người dùng đúng cái đã đổi.
class BackupReport {
  /// Số truyện (lịch sử đọc) được thêm hoặc đẩy tiến độ lên.
  final int readings;

  /// Số truyện được thêm vào tủ truyện.
  final int library;

  final bool settingsRestored;

  /// Số nguồn được giấu / hiện lại theo bản của máy kia.
  final int hiddenSources;

  const BackupReport({
    required this.readings,
    required this.library,
    required this.settingsRestored,
    this.hiddenSources = 0,
  });

  bool get isEmpty =>
      readings == 0 && library == 0 && hiddenSources == 0 && !settingsRestored;

  /// Câu tóm tắt hiện lên snackbar sau khi nhập.
  String get summary {
    if (isEmpty) {
      return 'Không có gì mới — máy này đã đọc xa hơn hoặc bằng file.';
    }
    final parts = <String>[
      if (readings > 0) '$readings truyện đã đọc',
      if (library > 0) '$library truyện thêm vào tủ',
      if (hiddenSources > 0) '$hiddenSources nguồn đã ẩn',
      if (settingsRestored) 'cài đặt',
    ];
    return 'Đã nhập ${parts.join(', ')}.';
  }
}

/// File sao lưu không dùng được — [message] đã là tiếng Việt cho người dùng.
class BackupFormatException implements Exception {
  final String message;
  const BackupFormatException(this.message);
  @override
  String toString() => message;
}

/// Chọn chỗ lưu file sao lưu — tách khỏi luồng UI để test dễ mock hơn.
///
/// Implement thật qua `file_picker`; test truyền giả. Trả null nếu người dùng
/// huỷ. Trả true nếu đã ghi xong.
Future<bool> saveBackupFile(String fileName, Uint8List bytes) async {
  final saved = await FilePicker.saveFile(
    dialogTitle: 'Lưu file sao lưu',
    fileName: fileName,
    bytes: bytes,
    type: FileType.custom,
    allowedExtensions: const ['json'],
    lockParentWindow: true,
  );
  return saved != null;
}

/// Chọn file sao lưu để nhập — tách cho test. Trả bytes hoặc null khi huỷ.
Future<Uint8List?> pickBackupFile() async {
  final picked = await FilePicker.pickFiles(
    dialogTitle: 'Chọn file sao lưu',
    type: FileType.custom,
    allowedExtensions: const ['json'],
    withData: true,
    lockParentWindow: true,
  );
  if (picked == null || picked.files.isEmpty) return null;
  return picked.files.first.bytes;
}

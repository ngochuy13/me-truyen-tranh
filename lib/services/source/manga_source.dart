import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'source_capabilities.dart';
import 'source_catalog.dart';

export 'source_catalog.dart' show MangaSource;
export 'source_capabilities.dart' show SourceCapabilities;

/// Đăng ký các nguồn có sẵn — danh sách metadata nằm trong [sourceCatalog]
/// (`source_catalog.dart`), phần này chỉ xử lý query/state.
///
/// TODO(BE): mới `mangadex`, `truyenqq`, `nettruyengg`, `nettruyenar` có backend
/// thật trong Flutter. Các nguồn còn lại là metadata-placeholder để hiển thị;
/// chúng không lọt vào [supported] nên người dùng không chọn được.
abstract final class SourceRegistry {
  static const List<MangaSource> all = sourceCatalog;

  /// Các nguồn có backend chạy thật — đây là thứ UI cho người dùng chọn.
  static List<MangaSource> get supported =>
      all.where((s) => s.hasBackend).toList();

  /// Nguồn mặc định khi mở app lần đầu (chưa có lựa chọn lưu).
  static MangaSource get fallback {
    for (final s in supported) {
      if (s.id == 'truyenqq') return s;
    }
    return supported.first;
  }

  /// Khả năng của nguồn đang chọn — tiện cho UI hỏi "nguồn này có X không".
  static SourceCapabilities capabilitiesOf(MangaSource? s) =>
      s?.capabilities ?? const SourceCapabilities();

  static MangaSource byId(String? id) {
    for (final s in supported) {
      if (s.id == id) return s;
    }
    return fallback;
  }
}

/// Nhớ nguồn đang chọn (shared_preferences).
class SourceStore {
  static const String _key = 'active_source';

  static Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key);
  }

  static Future<void> write(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, id);
  }
}

/// Nhớ các nguồn người dùng đã **giấu** khỏi màn Plugin.
///
/// Nguồn là site ngoài: có site chết hẳn, có site đổi tên miền rồi không bao
/// giờ trả dữ liệu nữa. Bỏ hẳn khỏi catalog thì người khác mất nguồn còn sống,
/// nên chỉ giấu khỏi danh sách của máy này — và luôn hiện lại được.
class HiddenSourceStore {
  static const String _key = 'hidden_sources';

  static Future<Set<String>> read() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_key) ?? const <String>[]).toSet();
  }

  static const String _keyAt = 'hidden_sources_at';

  static Future<void> write(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, ids.toList()..sort());
  }

  /// Lần cuối **máy này** đổi trạng thái giấu của từng nguồn (millis).
  ///
  /// Ghi cả lượt *hiện lại* chứ không chỉ lượt giấu: không có dấu cho lượt hiện
  /// lại thì máy kia (vẫn đang giấu nguồn đó) sẽ giấu lại ở vòng đồng bộ sau, và
  /// người dùng không bao giờ bỏ giấu được.
  static Future<Map<String, int>> readStamps() async {
    final prefs = await SharedPreferences.getInstance();
    return _stamps(prefs.getString(_keyAt));
  }

  static Future<void> writeStamps(Map<String, int> stamps) async {
    final prefs = await SharedPreferences.getInstance();
    final kept = {
      for (final id in (stamps.keys.toList()..sort()))
        if (stamps[id]! > 0) id: stamps[id]!,
    };
    await prefs.setString(_keyAt, jsonEncode(kept));
  }

  /// Giấu / hiện lại một nguồn, có đóng dấu thời gian cho đồng bộ. Trả về danh
  /// sách mới để nơi gọi vẽ lại ngay.
  static Future<Set<String>> setHidden(String id, bool hidden) async {
    final ids = await read();
    if (hidden ? !ids.add(id) : !ids.remove(id)) return ids;
    final stamps = await readStamps();
    // Dấu phải **luôn tiến**: bấm giấu rồi bấm hiện lại trong cùng một mili-giây
    // (hoặc đồng hồ máy chạy lùi) mà hai dấu bằng nhau thì luật hoà "giấu
    // thắng" sẽ nuốt mất lượt hiện lại.
    final now = DateTime.now().millisecondsSinceEpoch;
    final prev = stamps[id] ?? 0;
    await write(ids);
    await writeStamps({...stamps, id: now > prev ? now : prev + 1});
    return ids;
  }

  /// Trộn danh sách đã giấu từ gói `settings` của máy khác (file sao lưu hoặc
  /// bản kéo về từ đồng bộ). Trả về **số nguồn đổi trạng thái**.
  ///
  /// Trộn theo dấu thời gian **từng id**, không phải cả danh sách: hai máy giấu
  /// hai nguồn khác nhau thì giữ cả hai, còn giấu/hiện cùng một nguồn thì bên ra
  /// tay sau thắng. Hoà (cả hai cùng chưa có dấu — gói của bản app cũ) thì
  /// *giấu* thắng: bên kia biết site đã chết, máy này chỉ là chưa nghe tin.
  static Future<int> merge(Map<String, dynamic> settings) async {
    final rawIds = settings['hiddenSources'];
    if (rawIds is! List) return 0;
    final remote = rawIds
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    final rawAt = settings['hiddenSourcesAt'];
    final remoteAt = <String, int>{
      if (rawAt is Map)
        for (final e in rawAt.entries)
          if (_int(e.value) > 0) '${e.key}': _int(e.value),
    };

    final local = await read();
    final localAt = await readStamps();
    final ids = {...local, ...remote, ...localAt.keys, ...remoteAt.keys};

    final merged = <String>{};
    final mergedAt = <String, int>{};
    var changed = 0;
    for (final id in ids) {
      final lAt = localAt[id] ?? 0;
      final rAt = remoteAt[id] ?? 0;
      final lHidden = local.contains(id);
      final rHidden = remote.contains(id);
      final takeRemote = rAt > lAt || (rAt == lAt && rHidden);
      final hidden = takeRemote ? rHidden : lHidden;
      if (hidden) merged.add(id);
      final at = takeRemote ? rAt : lAt;
      if (at > 0) mergedAt[id] = at;
      if (hidden != lHidden) changed++;
    }
    if (changed == 0 && mergedAt.length == localAt.length) return 0;
    await write(merged);
    await writeStamps(mergedAt);
    return changed;
  }

  static Map<String, int> _stamps(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    final Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException {
      return const {}; // prefs hỏng -> coi như chưa có dấu, đừng làm sập app
    }
    if (parsed is! Map) return const {};
    return {
      for (final e in parsed.entries)
        if (_int(e.value) > 0) '${e.key}': _int(e.value),
    };
  }

  static int _int(Object? v) => switch (v) {
    final int v => v,
    final num v => v.toInt(),
    final String v => int.tryParse(v) ?? 0,
    _ => 0,
  };

  /// Các nguồn hiện ra ở màn Plugin.
  ///
  /// [current] luôn có mặt kể cả khi nằm trong [hidden]: giấu nốt nguồn đang
  /// dùng thì không còn dòng nào sáng lên để biết mình đang ở nguồn nào, và
  /// cũng hết đường đổi sang nguồn khác.
  static List<MangaSource> visible(
    List<MangaSource> all,
    Set<String> hidden,
    MangaSource current,
  ) => [
    for (final s in all)
      if (s.id == current.id || !hidden.contains(s.id)) s,
  ];
}

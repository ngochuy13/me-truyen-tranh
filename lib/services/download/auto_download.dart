import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/chapter.dart';
import '../../models/manga.dart';
import '../manga_api.dart';
import 'download_manager.dart';

/// "Tự tải chương khi đọc": khi mở một truyện, tự động xếp hàng tải về máy
/// [batchSize] chương kế tiếp chưa có — chương đã tải đọc được cả khi offline.
///
/// Chỉ tải qua WiFi/Ethernet (tránh ngốn 4G); không có mạng WiFi thì giữ trong
/// hàng đợi và tự tải tiếp ngay khi WiFi có lại. Việc tải ảnh thật do
/// [DownloadManager] lo — service này chỉ quyết định "với truyện này, tải
/// những chương nào" và gắn chúng vào hàng đợi của DownloadManager.
class AutoDownloadService {
  AutoDownloadService._();
  static final AutoDownloadService instance = AutoDownloadService._();

  /// Mỗi lượt tự tải tối đa bấy nhiêu chương (đủ để đọc tiếp mà không tốn
  /// nhiều dung lượng cùng lúc).
  static const int batchSize = 10;

  static const String _key = 'auto_download_enabled';

  final ValueNotifier<bool> enabled = ValueNotifier(true);

  /// Có WiFi/Ethernet hay không — chặn tải khi đang chỉ có mạng di động.
  final ValueNotifier<bool> wifiAllowed = ValueNotifier(true);

  MangaApi? _api;
  bool _running = false;
  int _gen = 0;

  /// Truyện đang chủ động tự tải (để không tải trùng khi mở lại cùng truyện).
  final Set<String> _activeMangas = {};

  Connectivity? _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  /// Bật/tắt tự tải và ghi nhớ (như `ThemeStore`). Tắt thì dừng mọi tự tải
  /// đang xếp; bật lại thì lần đọc sau chạy tiếp.
  Future<void> setEnabled(bool value) async {
    if (enabled.value == value) return;
    enabled.value = value;
    if (!value) _activeMangas.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
  }

  /// Bật khả năng tự tải + theo dõi loại mạng. Lỗi plugin (thiếu/crash) thì
  /// coi như có WiFi để không chặn tải, và nuốt lỗi cho khỏi spam.
  Future<void> configure({MangaApi? api, Connectivity? connectivity}) async {
    _api = api;
    _connectivity = connectivity ?? Connectivity();
    final prefs = await SharedPreferences.getInstance();
    enabled.value = prefs.getBool(_key) ?? true;

    if (_connSub != null) return;
    _connSub ??= _connectivity!.onConnectivityChanged.listen(
      _onConnectivity,
      onError: (_) => wifiAllowed.value = true,
    );
    // Kiểm tra ngay một lần lúc khởi động; lỗi thì coi như có mạng.
    _connectivity!.checkConnectivity().then(_onConnectivity).catchError((_) {});
  }

  void _onConnectivity(List<ConnectivityResult> results) {
    final wifi =
        results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet);
    final regained = wifi && !wifiAllowed.value;
    wifiAllowed.value = wifi;
    // Vừa có WiFi lại -> tiếp tục hàng đợi đang chờ.
    if (regained) _process();
  }

  /// Gọi khi bắt đầu đọc một truyện. Chỉ tự tải nếu người dùng đã bật tính năng
  /// và đang có WiFi.
  void onRead(Manga manga, List<Chapter> allChapters) {
    if (!enabled.value) return;
    if (allChapters.isEmpty) return;
    if (!_activeMangas.add(manga.id)) return; // đang tự tải truyện này rồi
    _process();
  }

  /// Tắt khi xong truyện để lần mở sau tự tải lại từ đầu (nếu còn sót).
  void clearActive(String mangaId) => _activeMangas.remove(mangaId);

  @visibleForTesting
  void resetForTest() {
    _gen++;
    _running = false;
    _activeMangas.clear();
    wifiAllowed.value = true;
    enabled.value = true;
  }

  Future<void> _process() async {
    if (_running) return;
    _running = true;
    final gen = _gen;
    final api = _api;
    try {
      // Mỗi truyện đang chủ động: tải nốt batch chương kế tiếp chưa có.
      // `_activeMangas` có thể đổi giữa chừng (onRead thêm mới) nên lặp tới khi
      // không còn truyện nào cần tải thêm.
      while (true) {
        if (api == null) return;
        if (!enabled.value) {
          _activeMangas.clear();
          return;
        }
        if (!wifiAllowed.value) return; // chờ WiFi, listener sẽ gọi lại

        String? nextManga;
        for (final id in _activeMangas) {
          nextManga = id;
          break;
        }
        if (nextManga == null) return;
        final more = await _downloadBatch(api, nextManga, gen);
        if (gen != _gen) return;
        if (!more) _activeMangas.remove(nextManga);
      }
    } finally {
      if (gen == _gen) _running = false;
    }
  }

  /// Tải một loạt chương kế tiếp của [mangaId] chưa có trên máy. Trả `true` nếu
  /// còn chương phía sau để tải tiếp, `false` nếu hết.
  ///
  /// Không tự quản lý danh sách chương: hỏi API từng lần để bắt cả chương mới
  /// ra. Lỗi mạng giữa chừng thì dừng — hàng đợi DownloadManager vẫn giữ chương
  /// đã gắn, tải tiếp lần sau.
  Future<bool> _downloadBatch(MangaApi api, String mangaId, int gen) async {
    final dm = DownloadManager.instance;
    final List<Chapter> chapters;
    try {
      chapters = await api.fetchChapters(mangaId);
    } catch (_) {
      return false; // mất mạng — dừng, chờ WiFi/tắt/mở lại
    }
    if (gen != _gen) return false;

    // Cần một object truyện để enqueue (chỉ dùng id/title).
    final manga = Manga(id: mangaId, title: chapters.first.display);

    bool isPending(Chapter c) {
      final key = '${manga.id}:${c.id}';
      return dm.isDownloaded(manga.id, c.id) ||
          dm.tasks.any((t) => t.key == key);
    }

    final todo = pickBatch(chapters, isPending: isPending);
    if (todo.isEmpty) return false; // hết chương để tự tải

    // Cần URL trang từng chương mới enqueue được — tải tuần tự, chương lỗi thì
    // bỏ qua chứ không làm kẹt cả loạt.
    for (final c in todo) {
      if (gen != _gen) return false;
      if (!wifiAllowed.value) return true; // mất WiFi giữa chừng — tải tiếp sau
      try {
        final pages = await api.fetchChapterPages(c.id);
        if (pages.isEmpty) continue;
        await dm.enqueue(manga: manga, chapter: c, pages: pages);
      } catch (_) {
        // Chương này tải không được — thử chương sau.
        continue;
      }
    }
    if (gen != _gen) return false;
    // Còn chương phía sau chưa xét (todo đầy 10) thì tiếp tục; không thì thôi.
    return todo.length >= batchSize;
  }

  /// Chọn [batchSize] chương kế tiếp chưa có trên máy/chưa xếp hàng, theo thứ
  /// tự từ đầu (chương 1 trước). Thuần cho test quyết định mà không cần mạng.
  ///
  /// [isPending] trả `true` nếu chương đã được tải về hoặc đã ở trong hàng đợi
  /// (bỏ qua, không xếp lại).
  static List<Chapter> pickBatch(
    List<Chapter> chapters, {
    required bool Function(Chapter) isPending,
  }) {
    final todo = <Chapter>[];
    for (final c in chapters) {
      if (todo.length >= batchSize) break;
      if (isPending(c)) continue;
      todo.add(c);
    }
    return todo;
  }
}

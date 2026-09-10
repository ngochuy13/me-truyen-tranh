import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import '../../models/manga.dart';
import '../source/manga_source.dart';
import 'manga_merge.dart';

/// Nạp một trang của **một** nguồn.
///
/// Trả `null` = nguồn này không phục vụ được bộ lọc hiện tại (vd người dùng
/// chọn ngôn ngữ nguồn đó không có) -> bỏ nguồn khỏi lượt gom, khác hẳn với
/// `[]` nghĩa là "đã hết truyện".
typedef SourcePageLoader =
    Future<List<Manga>?> Function(MangaSource source, int page);

/// Gom danh sách truyện từ **nhiều nguồn** thành một dòng chảy duy nhất.
///
/// Cách chạy là *đệm + xen kẽ vòng tròn*: lượt đầu gọi trang-1 của các nguồn
/// (giới hạn [_kConcurrency] request cùng lúc, **theo đợt**, đủ hàng thì dừng),
/// giữ kết quả trong đệm riêng của từng nguồn, rồi rút xoay vòng mỗi nguồn một
/// truyện. Nguồn nào cạn đệm mới bị gọi trang tiếp.
///
/// Vì sao không gọi thẳng "trang N của tất cả các nguồn" mỗi lần cuộn: mỗi lần
/// chạm đáy là hàng chục request và vài trăm truyện đổ vào một lượt — nóng máy,
/// tốn pin, và RAM ảnh bìa phình trên điện thoại.
///
/// Xen kẽ vòng tròn cũng quyết định **thứ tự** hiển thị: trang chủ trộn đều
/// các nguồn thay vì 20 truyện của nguồn A rồi mới tới nguồn B.
class MultiSourceFeed {
  MultiSourceFeed({
    required List<MangaSource> sources,
    required SourcePageLoader load,
    MangaSource? preferred,
    // ignore: prefer_initializing_formals — tham số public, field private
  }) : _load = load,
       _lanes = [for (final s in sources) _Lane(s)],
       _merger = MangaMerger(preferredSourceId: preferred?.id);

  final SourcePageLoader _load;
  final List<_Lane> _lanes;
  final MangaMerger _merger;

  /// Số truyện trả về mỗi lượt — đủ kín 2-3 màn hình mà không nạp thừa.
  static const int batchSize = 24;

  /// Số request song song tối đa. Đặt thấp có chủ ý: mở hàng chục kết nối cùng
  /// lúc trên mạng di động thì các nguồn tự làm chậm lẫn nhau.
  static const int _kConcurrency = 6;

  /// Hạn chờ riêng cho mỗi nguồn trong một lượt gom: ở đây một nguồn ì không
  /// được phép giữ cả trang chủ.
  static const Duration _kLaneTimeout = Duration(seconds: 12);

  /// Bỏ kết quả của lượt tải đã bị [reset] cắt ngang.
  int _generation = 0;

  /// Tình hình lượt gom — UI đọc để nói rõ đang lấy truyện từ mấy nguồn và
  /// mấy nguồn đang lỗi, thay vì để "thiếu truyện" thành chuyện bí ẩn.
  FeedScope get scope => FeedScope(
    total: _lanes.length,
    failed: _lanes.where((l) => l.failed).length,
  );

  /// Đã vét sạch mọi nguồn chưa.
  bool get exhausted => _lanes.every((l) => !l.live && l.buffer.isEmpty);

  /// Bắt đầu lại từ đầu (kéo làm mới / đổi bộ lọc): xoá đệm, quên những truyện
  /// đã phát, và cho các nguồn từng lỗi một cơ hội nữa.
  void reset() {
    _generation++;
    for (final lane in _lanes) {
      lane.reset();
    }
    _merger.reset();
  }

  /// Ghi nhận các truyện đã hiện sẵn trên màn (dựng lại từ cache đĩa) là "đã
  /// phát", để lượt gom kế tiếp không đổ lại đúng những truyện đó.
  void skip(Iterable<Manga> shown) => _merger.take(shown.toList());

  /// Lượt truyện kế tiếp, đã gộp bản trùng giữa các nguồn. Rỗng = hết thật.
  Future<List<Manga>> nextBatch() async {
    final generation = _generation;
    final out = <Manga>[];
    // Lặp cho tới khi có ít nhất một truyện mới: cả một lượt có thể bị gộp/loại
    // sạch (toàn bản trùng của truyện đã hiện). Trả rỗng lúc đó là báo cho
    // danh sách "hết truyện" trong khi còn hàng chục nguồn chưa đụng tới.
    while (out.isEmpty && !exhausted) {
      await _refill();
      if (_generation != generation) return const [];
      final raw = _drain();
      if (raw.isEmpty) break;
      out.addAll(_merger.take(raw));
    }
    return out;
  }

  /// Nạp trang kế tiếp cho các nguồn đang cạn đệm — **theo từng đợt
  /// [_kConcurrency] nguồn, đủ hàng thì dừng**.
  ///
  /// Chờ cho xong hết mọi nguồn rồi mới vẽ là trang chủ đứng hình vài giây mỗi
  /// lần mở app, đúng bằng nguồn chậm nhất. Các nguồn còn lại vẫn "đói" và sẽ
  /// được nạp ở lượt cuộn sau, nên không nguồn nào bị bỏ rơi.
  Future<void> _refill() async {
    final hungry = [
      for (final lane in _lanes)
        if (lane.live && lane.buffer.isEmpty) lane,
    ];
    for (var i = 0; i < hungry.length; i += _kConcurrency) {
      final wave = hungry.sublist(i, math.min(i + _kConcurrency, hungry.length));
      await Future.wait([for (final lane in wave) _fetchLane(lane)]);
      if (_buffered >= batchSize) return; // đủ kín màn, để dành nguồn sau
    }
  }

  /// Tổng số truyện đang nằm trong đệm của mọi nguồn.
  int get _buffered => _lanes.fold(0, (sum, lane) => sum + lane.buffer.length);

  Future<void> _fetchLane(_Lane lane) async {
    final generation = _generation;
    try {
      final list = await _load(lane.source, lane.page).timeout(_kLaneTimeout);
      if (_generation != generation) return;
      if (list == null || list.isEmpty) {
        lane.done = true; // không phục vụ bộ lọc này, hoặc đã hết truyện
        return;
      }
      lane.page++;
      lane.buffer.addAll([for (final m in list) m.withOrigin(lane.source.id)]);
    } catch (_) {
      // Một site chết không được phép làm hỏng cả trang chủ. Đánh dấu bỏ cuộc
      // tới hết phiên gom này; [reset] (kéo làm mới) cho nó cơ hội trở lại.
      if (_generation == generation) lane.failed = true;
    }
  }

  /// Rút [batchSize] truyện, xoay vòng mỗi nguồn một truyện.
  List<Manga> _drain() {
    final out = <Manga>[];
    var served = true;
    while (out.length < batchSize && served) {
      served = false;
      for (final lane in _lanes) {
        if (lane.buffer.isEmpty) continue;
        out.add(lane.buffer.removeFirst());
        served = true;
        if (out.length >= batchSize) break;
      }
    }
    return out;
  }
}

/// Một nguồn trong lượt gom: con trỏ trang + đệm truyện chưa phát.
class _Lane {
  _Lane(this.source);

  final MangaSource source;
  final Queue<Manga> buffer = Queue<Manga>();
  int page = 1;

  /// Đã vét hết truyện, hoặc nguồn không phục vụ được bộ lọc hiện tại.
  bool done = false;

  /// Bỏ cuộc vì lỗi mạng / quá hạn chờ.
  bool failed = false;

  bool get live => !done && !failed;

  void reset() {
    buffer.clear();
    page = 1;
    done = false;
    failed = false;
  }
}

/// Tình hình một lượt gom đa nguồn.
class FeedScope {
  /// Số nguồn tham gia lượt gom này.
  final int total;

  /// Số nguồn đã bỏ cuộc (lỗi mạng hoặc quá hạn chờ).
  final int failed;

  const FeedScope({required this.total, required this.failed});

  /// Số nguồn còn trả được dữ liệu.
  int get live => total - failed;

  /// Có nguồn nào đang hỏng không — trang chủ treo cảnh báo bấm-để-thử-lại.
  bool get degraded => failed > 0;
}

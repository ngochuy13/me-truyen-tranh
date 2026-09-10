import '../../models/manga.dart';
import '../../utils/vietnamese.dart';

/// Vân tay nhận ra "cùng một truyện" giữa các nguồn khác nhau.
///
/// Các site clone (họ truyenfull) chép chung một kho: cùng tên, cùng tác giả,
/// khác id. Không có id chung nào để đối chiếu nên chỉ còn tên + tác giả.
class MangaFingerprint {
  /// Tên đã chuẩn hoá (bỏ dấu, bỏ dấu câu).
  final String name;

  /// Tác giả đã chuẩn hoá. **Rỗng** khi nguồn chưa có dữ liệu tác giả —
  /// nghĩa là "chưa biết", không phải "tác giả tên là rỗng".
  final String author;

  const MangaFingerprint({required this.name, required this.author});

  factory MangaFingerprint.of(Manga m) => MangaFingerprint(
    name: foldForMatch(m.title),
    // Nhiều nguồn liệt kê cả tác giả gốc lẫn nhóm dịch, thứ tự mỗi nơi một
    // kiểu — sắp lại rồi mới nối, không thì cùng một truyện ra hai vân tay.
    author: _foldAuthor(
      (m.authors.map(foldForMatch).where((a) => a.isNotEmpty).toList()..sort())
          .join(' '),
    ),
  );

  /// Không có tên để so — nguồn trả thẻ hỏng, hoặc tên toàn ký tự lạ.
  ///
  /// Phải chặn riêng: khoá rỗng khớp với mọi khoá rỗng khác, nên để lọt là mọi
  /// truyện không tên trên mọi nguồn dồn thành **một** thẻ.
  ///
  /// Từng cân nhắc chặn thêm cả "tên quá ngắn" cho các nhan đề chung chung
  /// (`"Tổng hợp"`) — bỏ, vì đo bằng độ dài thì `"Tru Tiên"` cũng dính. Vế tác
  /// giả trong [matches] mới là chỗ ngăn hai bộ truyện khác nhau bị gộp.
  bool get isBlank => name.isEmpty;

  /// Cùng một truyện khi **tên trùng** và tác giả **không mâu thuẫn** — trùng
  /// nhau, hoặc ít nhất một bên chưa có dữ liệu.
  ///
  /// Cố tình dễ dãi ở vế tác giả: nguồn cào HTML rất hay bỏ trống ô tác giả,
  /// siết chặt thì trang chủ đầy thẻ trùng đúng như khi chưa gộp.
  bool matches(MangaFingerprint other) {
    if (name != other.name) return false;
    if (author.isEmpty || other.author.isEmpty) return true;
    return author == other.author;
  }

  /// Chỗ trống mà nguồn điền thay cho tác giả thật — coi như chưa biết.
  static const _kPlaceholders = {
    'dang cap nhat',
    'chua ro',
    'khong ro',
    'khuyet danh',
    'suu tam',
    'unknown',
    'updating',
    'n a',
  };

  static String _foldAuthor(String raw) {
    final folded = foldForMatch(raw);
    return _kPlaceholders.contains(folded) ? '' : folded;
  }
}

/// Gộp truyện trùng giữa các nguồn, **có nhớ qua từng lượt tải**.
///
/// Một lượt gom lấy về vài trăm truyện của hàng chục nguồn, trong đó cùng một
/// bộ truyện xuất hiện cả chục lần. [take] gộp chúng thành một thẻ mang huy
/// hiệu "N nguồn", và bỏ hẳn những bộ đã phát ra ở lượt trước — nếu không,
/// cuộn xuống là gặp lại đúng danh sách vừa đọc.
///
/// Có trạng thái (nhớ những gì đã phát) nên mỗi feed giữ một bộ trộn riêng và
/// gọi [reset] khi người dùng kéo làm mới.
class MangaMerger {
  MangaMerger({this.preferredSourceId});

  /// Nguồn **ưu tiên** khi một truyện có mặt ở nhiều nguồn — đó là nguồn người
  /// dùng chọn ở tab Nguồn.
  ///
  /// Sau khi trang chủ gom mọi nguồn, nút chọn nguồn mất việc cũ (nó không còn
  /// quyết định nội dung). Đây là việc mới của nó: bản của nguồn được chọn
  /// đứng làm đại diện cho thẻ gộp, nên "nguồn tôi tin nhất" vẫn là nguồn mở
  /// ra khi bấm vào truyện.
  final String? preferredSourceId;

  /// Vân tay đã phát ra, gom theo tên để tra trong nhóm nhỏ thay vì quét cả
  /// danh sách — một phiên cuộn dài tích đến hàng nghìn mục.
  final Map<String, List<MangaFingerprint>> _emitted = {};

  void reset() => _emitted.clear();

  /// Gộp [batch] rồi loại những truyện đã phát ra trước đó. Thứ tự các truyện
  /// còn lại giữ nguyên như [batch] (feed đã trộn xen kẽ nguồn từ trước).
  List<Manga> take(List<Manga> batch) {
    final groups = <_Group>[];
    final byName = <String, List<_Group>>{};

    for (final story in batch) {
      final print = MangaFingerprint.of(story);
      if (print.isBlank) {
        groups.add(_Group(print, story)); // đứng riêng, không gộp với ai
        continue;
      }
      if (_alreadyEmitted(print)) continue;
      final sameName = byName.putIfAbsent(print.name, () => []);
      final hit = _firstMatch(sameName, print);
      if (hit != null) {
        hit.add(story);
        continue;
      }
      final group = _Group(print, story);
      groups.add(group);
      sameName.add(group);
    }

    for (final group in groups) {
      if (group.print.isBlank) continue;
      (_emitted[group.print.name] ??= []).add(group.print);
    }
    return [for (final g in groups) g.collapse(preferredSourceId)];
  }

  bool _alreadyEmitted(MangaFingerprint print) {
    for (final seen in _emitted[print.name] ?? const <MangaFingerprint>[]) {
      if (seen.matches(print)) return true;
    }
    return false;
  }

  static _Group? _firstMatch(List<_Group> groups, MangaFingerprint print) {
    for (final g in groups) {
      if (g.print.matches(print)) return g;
    }
    return null;
  }
}

/// Một nhóm các bản cùng một truyện đến từ nhiều nguồn.
class _Group {
  final MangaFingerprint print;
  final List<Manga> versions;

  _Group(this.print, Manga first) : versions = [first];

  void add(Manga s) => versions.add(s);

  /// Một thẻ đại diện cho cả nhóm: **bản của [preferredSourceId]** nếu nhóm có,
  /// không thì bản đầu (nguồn được xen kẽ tới trước). Bản đại diện được **vá
  /// những ô trống** bằng dữ liệu của các bản còn lại — nguồn A thiếu bìa mà
  /// nguồn B có thì thẻ vẫn có bìa. Các bản còn lại thành [Manga.mirrors] để
  /// trang chi tiết cho chọn đọc ở nguồn khác.
  Manga collapse(String? preferredSourceId) {
    if (versions.length == 1) return versions.first;
    final rep = _representative(preferredSourceId);
    final others = [
      for (final v in versions)
        if (!identical(v, rep)) v,
    ];
    var merged = rep;
    for (final other in others) {
      merged = merged.fillGapsFrom(other);
    }
    return merged.withOrigin(
      rep.sourceId,
      // Cắt mirrors của chính các bản phụ: quan hệ này chỉ một tầng, giữ đệ quy
      // là nhân bản dữ liệu vô ích trong cache lẫn RAM.
      mirrors: [for (final o in others) o.withOrigin(o.sourceId)],
    );
  }

  Manga _representative(String? preferredSourceId) {
    if (preferredSourceId == null) return versions.first;
    for (final v in versions) {
      if (v.sourceId == preferredSourceId) return v;
    }
    return versions.first;
  }
}

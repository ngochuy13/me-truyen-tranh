import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cách ảnh truyện khớp vào màn hình khi đọc.
enum ReaderFit {
  /// Kín chiều ngang — ảnh rộng tới mép màn hình, cao theo tỉ lệ thật. Đúng
  /// cách đọc truyện tranh dải dọc (mặc định).
  width,

  /// Thu cả trang vào khung nhìn — ảnh không bao giờ bị cắt theo chiều cao.
  screen,
}

/// Cách trình bày trang khi đọc.
enum ReaderMode {
  /// Dải dọc liên tục: mọi trang xếp chồng, cuộn một mạch (mặc định).
  vertical,

  /// Lật trang kiểu sách, đọc phải → trái (RTL) như truyện tranh Nhật Bản:
  /// mỗi lần lật một trang trọn màn hình, trang một nằm bên phải, vuốt phải →
  /// trái để sang trang sau.
  paged,
}

/// Một tông nền canvas cho trình đọc. Giữ theo [id] chứ không theo chỉ số:
/// chèn thêm tông màu vào bảng sẽ làm lệch các lựa chọn đã lưu.
@immutable
class ReaderBackground {
  final String id;
  final String name;
  final Color color;
  const ReaderBackground(this.id, this.name, this.color);
}

/// Bảng tông nền: từ tối (mặc định, ảnh nổi bật) đến sáng/giấy.
const List<ReaderBackground> kReaderBackgrounds = [
  ReaderBackground('black', 'Đen', Color(0xFF000000)),
  ReaderBackground('ink', 'Than', Color(0xFF141414)),
  ReaderBackground('slate', 'Đá', Color(0xFF1E2430)),
  ReaderBackground('blue', 'Xanh đêm', Color(0xFF0E2433)),
  ReaderBackground('gray', 'Xám', Color(0xFF2E2E2E)),
  ReaderBackground('white', 'Trắng', Color(0xFFF6F6F4)),
  ReaderBackground('cream', 'Kem', Color(0xFFE8E2D0)),
  ReaderBackground('sepia', 'Nâu', Color(0xFFE5D8C5)),
];

ReaderBackground readerBackgroundById(String id) =>
    kReaderBackgrounds.firstWhere((bg) => bg.id == id);

/// Tuỳ chọn hiển thị của trình đọc truyện tranh.
///
/// Đổi nền/kiểu khớp/khoảng cách trang là thay đổi trực quan — mọi thứ đều
/// "sống": sheet cài đặt kéo là dải đọc đổi theo ngay qua
/// [ReaderDisplayStore.display].
@immutable
class ReaderDisplay {
  final String backgroundId;
  final ReaderFit fit;
  final double gap;
  final ReaderMode mode;

  const ReaderDisplay({
    required this.backgroundId,
    required this.fit,
    required this.gap,
    this.mode = ReaderMode.vertical,
  });

  static const defaultGap = 0.0;
  static const maxGap = 24.0;

  Color get background => readerBackgroundById(backgroundId).color;

  ReaderDisplay copyWith({
    String? backgroundId,
    ReaderFit? fit,
    double? gap,
    ReaderMode? mode,
  }) => ReaderDisplay(
    backgroundId: backgroundId ?? this.backgroundId,
    fit: fit ?? this.fit,
    gap: gap ?? this.gap,
    mode: mode ?? this.mode,
  );

  @override
  bool operator ==(Object other) =>
      other is ReaderDisplay &&
      other.backgroundId == backgroundId &&
      other.fit == fit &&
      other.gap == gap &&
      other.mode == mode;

  @override
  int get hashCode => Object.hash(backgroundId, fit, gap, mode);
}

/// Nơi giữ tuỳ chọn hiển thị trình đọc, có nhớ lựa chọn (như `ThemeStore`).
class ReaderDisplayStore {
  ReaderDisplayStore._();
  static final ReaderDisplayStore instance = ReaderDisplayStore._();

  static const String _key = 'reader_display';

  final ValueNotifier<ReaderDisplay> display = ValueNotifier(
    const ReaderDisplay(
      backgroundId: 'black',
      fit: ReaderFit.width,
      gap: ReaderDisplay.defaultGap,
    ),
  );

  /// Đọc lựa chọn đã lưu. Gọi một lần lúc bootstrap.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    // Bản ghi cũ chỉ có 3 phần (trước khi có chế độ lật trang) -> mặc định dải
    // dọc, không bắt người dùng phải chọn lại. Nhận cả bản 4 phần mới.
    final parts = raw.split('|');
    if (parts.length < 3) return;
    final fit = switch (parts[1]) {
      'screen' => ReaderFit.screen,
      _ => ReaderFit.width,
    };
    final gap = double.tryParse(parts[2]) ?? ReaderDisplay.defaultGap;
    // id nền không còn trong bảng -> giữ mặc định thay vì đọc lệch.
    final backgroundId = kReaderBackgrounds.any((bg) => bg.id == parts[0])
        ? parts[0]
        : 'black';
    final mode = parts.length > 3 && parts[3] == 'paged'
        ? ReaderMode.paged
        : ReaderMode.vertical;
    display.value = ReaderDisplay(
      backgroundId: backgroundId,
      fit: fit,
      gap: gap,
      mode: mode,
    );
  }

  /// Đổi tuỳ chọn và ghi nhớ. Trả ngay để sheet cài đặt bỏ qua [Future].
  void set(ReaderDisplay value) {
    if (display.value == value) return;
    display.value = value;
    final prefs = SharedPreferences.getInstance();
    prefs.then(
      (p) => p.setString(
        _key,
        '${value.backgroundId}|${value.fit.name}|${value.gap}|${value.mode.name}',
      ),
    );
  }
}

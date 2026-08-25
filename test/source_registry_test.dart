import 'package:flutter_test/flutter_test.dart';

import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/source/manga_source.dart';
import 'package:me_truyen_tranh/services/source/source_catalog.dart';

/// Lưới an toàn cho đợt thêm nguồn: `sourceCatalog` (metadata) và bảng backend
/// của `MangaApi` (code chạy thật) là hai danh sách rời nhau, rất dễ trôi lệch.
/// Đăng ký backend mà quên bật `hasBackend: true` -> nguồn không hiện ra cho
/// người dùng chọn; bật cờ mà quên đăng ký backend -> chọn vào là dữ liệu lặng
/// lẽ quay về nguồn khác. Cả hai chiều đều phải làm test này đỏ.
void main() {
  Set<String> catalogIdsWithBackend() =>
      sourceCatalog.where((s) => s.hasBackend).map((s) => s.id).toSet();

  MangaSource catalogEntry(String id) =>
      sourceCatalog.firstWhere((s) => s.id == id);

  test('nguồn hasBackend khớp đúng backend MangaApi đăng ký', () {
    expect(MangaApi().backendIds, catalogIdsWithBackend());
  });

  test('mỗi id trong sourceCatalog là duy nhất', () {
    final ids = sourceCatalog.map((s) => s.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  /// Test trên đối chiếu hai danh sách với nhau nên vẫn xanh khi cả hai cùng
  /// trôi (đổi tên/bỏ nguồn fallback là sửa catalog lẫn bảng backend một lượt).
  /// Neo thêm vào nguồn app **thật sự mở lúc khởi động**: thiếu backend cho nó
  /// là `MangaApi()` ném ngay từ constructor.
  test('C2: bảng đăng ký mặc định phải có backend cho nguồn fallback', () {
    expect(MangaApi().backendIds, contains(SourceRegistry.fallback.id));
  });

  /// Thay cho chốt compile-time đã mất khi `SourceBackend` có `referer` mặc
  /// định: referer sai host thì CDN trả 403 và ảnh chỉ im lặng không hiện —
  /// không exception, không log. Nguồn scraper sắp thêm (nettruyen*, foxtruyen)
  /// đều bắt buộc header này nên phải đối chiếu với host trong catalog.
  test(
    'A6: referer của backend đăng ký phải đúng host nguồn trong catalog',
    () {
      MangaApi.defaultBackends().forEach((id, make) {
        final referer = make().referer;
        if (referer == null) return;
        expect(
          Uri.parse(referer).host,
          catalogEntry(id).host,
          reason: 'referer nguồn "$id" trỏ sai host',
        );
        expect(
          referer,
          endsWith('/'),
          reason: 'referer nguồn "$id" phải là origin kết thúc bằng "/"',
        );
      });
    },
  );
}

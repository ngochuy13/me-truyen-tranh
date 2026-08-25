import 'package:flutter_test/flutter_test.dart';

import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/source/source_catalog.dart';

/// Lưới an toàn cho đợt thêm nguồn: `sourceCatalog` (metadata) và bảng backend
/// của `MangaApi` (code chạy thật) là hai danh sách rời nhau, rất dễ trôi lệch.
/// Đăng ký backend mà quên bật `hasBackend: true` -> nguồn không hiện ra cho
/// người dùng chọn; bật cờ mà quên đăng ký backend -> chọn vào là dữ liệu lặng
/// lẽ quay về nguồn khác. Cả hai chiều đều phải làm test này đỏ.
void main() {
  Set<String> catalogIdsWithBackend() =>
      sourceCatalog.where((s) => s.hasBackend).map((s) => s.id).toSet();

  test('nguồn hasBackend khớp đúng backend MangaApi đăng ký', () {
    expect(MangaApi().backendIds, catalogIdsWithBackend());
  });

  test('mỗi id trong sourceCatalog là duy nhất', () {
    final ids = sourceCatalog.map((s) => s.id).toList();
    expect(ids.toSet().length, ids.length);
  });
}

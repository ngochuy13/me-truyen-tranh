import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/services/download/download_manager.dart';
import 'package:me_truyen_tranh/services/source/image_headers.dart';

/// Header tải ảnh download phụ thuộc nguồn đang chọn (qua [ImageHeaders])
/// — kiểm cả hai nhánh: null (MangaDex) và có Referer (TruyenQQ, CDN chặn
/// hotlink). Reset singleton giữa các case vì nó là toàn cục dùng chung.
void main() {
  tearDown(() {
    ImageHeaders.instance.referer.value = null;
  });

  test('downloadImageHeaders: null referer → không header (MangaDex)', () {
    ImageHeaders.instance.referer.value = null;
    expect(downloadImageHeaders(), isEmpty);
  });

  test('downloadImageHeaders: có referer → gửi đúng nguồn', () {
    ImageHeaders.instance.referer.value = 'https://truyenqqko.com/';
    expect(downloadImageHeaders(), {'Referer': 'https://truyenqqko.com/'});
  });
}

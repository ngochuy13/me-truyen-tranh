import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/utils/cover_prefetch.dart';

/// Util prefetch bìa: decodeWidth phải ra đúng cỡ hiển thị × DPR nhưng chặn
/// cứng 720px; prefetchCovers phải bỏ qua bìa rỗng/null và danh sách trống mà
/// không ném (fire-and-forget, nuốt lỗi tải từng ảnh là chuyện render sau).
void main() {
  test('decodeWidth = cỡ hiển thị × DPR', () {
    expect(decodeWidth(200, 1.0), 200);
    expect(decodeWidth(200, 2.0), 400);
    expect(decodeWidth(150, 3.0), 450);
  });

  test('decodeWidth chặn cứng trần 720', () {
    expect(decodeWidth(1000, 2.0), 720);
    expect(decodeWidth(500, 3.0), 720);
  });

  test('prefetchCovers bỏ qua danh sách rỗng, không ném', () {
    expect(() => prefetchCovers(const []), returnsNormally);
    expect(() => prefetchCovers(const [], count: 0), returnsNormally);
  });

  test('prefetchCovers bỏ qua bìa null/rỗng, không ném', () {
    // Không dùng URL thật — resolve ảnh trong widget test sẽ đụng HTTP thật
    // và gây exception console ồn; test chỉ gác nhánh bỏ-qua không đụng mạng.
    final covers = [
      const Manga(id: 'a', title: 'A'),
      const Manga(id: 'b', title: 'B', coverUrl: ''),
      const Manga(id: 'c', title: 'C', coverUrl: ''),
    ];
    expect(() => prefetchCovers(covers, count: 10), returnsNormally);
  });
}

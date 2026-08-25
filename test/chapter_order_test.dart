import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/services/source/chapter_order.dart';

/// `oldestFirst` giữ hợp đồng "cũ → mới" của `SourceBackend.fetchChapters`.
/// Sai thứ tự này là nút "Đọc từ đầu" mở chương mới nhất và "Chương sau"
/// trong trình đọc lùi về chương cũ.
void main() {
  List<Chapter> chapters(List<String?> numbers) => [
    for (final n in numbers) Chapter(id: 'c$n', title: 'Chương $n', number: n),
  ];

  List<String?> numbersOf(List<Chapter> list) =>
      list.map((c) => c.number).toList();

  test('nguồn liệt kê ngược (mới nhất trước) thì đảo lại', () {
    // Đúng dữ liệu TruyenQQ trả về.
    final out = oldestFirst(chapters(['4', '3', '2.2', '2.1', '2', '1']));
    expect(numbersOf(out), ['1', '2', '2.1', '2.2', '3', '4']);
  });

  test('nguồn đã liệt kê xuôi thì giữ nguyên', () {
    final input = chapters(['1', '2', '3', '4']);
    expect(numbersOf(oldestFirst(input)), ['1', '2', '3', '4']);
  });

  test('danh sách 0/1 chương thì trả nguyên', () {
    expect(oldestFirst(const <Chapter>[]), isEmpty);
    expect(numbersOf(oldestFirst(chapters(['7']))), ['7']);
  });

  test('mục không đánh số vẫn theo đúng chiều của phần đánh số', () {
    // "Ngoại truyện" không sort được theo số — đảo mới giữ đúng chỗ của nó.
    final out = oldestFirst(chapters(['3', null, '2', '1']));
    expect(numbersOf(out), ['1', '2', null, '3']);
  });

  test('không đọc được số nào để so thì giữ nguyên, không đoán mò', () {
    final out = oldestFirst(chapters([null, null, null]));
    expect(out.length, 3);
    expect(numbersOf(out), [null, null, null]);
  });
}

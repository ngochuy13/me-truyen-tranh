import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/pages/duplicates_page.dart';

void main() {
  Manga m(String title, {String id = ''}) =>
      Manga(id: id, title: title, authors: const [], genres: const []);

  group('findDuplicates', () {
    test('tủ rỗng → không nhóm nào', () {
      expect(findDuplicates([]), isEmpty);
    });

    test('mọi tiêu đề đều khác nhau → không nhóm nào', () {
      final items = [m('Conan'), m('Doraemon'), m('One Piece')];
      expect(findDuplicates(items), isEmpty);
    });

    test(
      'hai bản khác chữ hoa/thường hoặc khoảng trắng vẫn gom thành 1 nhóm',
      () {
        final items = [m('One Piece'), m('  one   piece '), m('One piece')];
        final groups = findDuplicates(items);
        expect(groups, hasLength(1));
        expect(groups.single.count, 3);
        // Nhãn dùng tiêu đề gốc đầu tiên gặp, không phải key chuẩn hoá.
        expect(groups.single.title, 'One Piece');
      },
    );

    test('nhiều nhóm trùng khác nhau tách riêng', () {
      final items = [
        m('Conan'),
        m('Conan'),
        m('Doraemon'),
        m('Doraemon'),
        m('Doraemon'),
        m('Solo'),
      ];
      final groups = findDuplicates(items);
      expect(groups, hasLength(2));
      final conan = groups.singleWhere((g) => g.title == 'Conan');
      final dora = groups.singleWhere((g) => g.title == 'Doraemon');
      expect(conan.count, 2);
      expect(dora.count, 3);
    });
  });
}

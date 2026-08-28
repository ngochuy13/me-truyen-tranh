import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/services/storage/search_history_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lịch sử tìm kiếm: ghép/dedupe/cắt max, thêm/xoá/clear qua shared_preferences.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final store = SearchHistoryStore.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('merge (thuần)', () {
    test('bỏ từ khoá rỗng/whitespace → giữ nguyên danh sách', () {
      expect(SearchHistoryStore.merge(['a'], ''), ['a']);
      expect(SearchHistoryStore.merge(['a'], '   '), ['a']);
    });

    test('từ mới đứng đầu, giữ thứ tự các từ còn lại', () {
      expect(SearchHistoryStore.merge(['a', 'b'], 'c'), ['c', 'a', 'b']);
    });

    test('dedupe không phân biệt hoa/thường, từ cũ đẩy lên đầu', () {
      expect(SearchHistoryStore.merge(['One', 'two'], 'ONE'), ['ONE', 'two']);
      expect(SearchHistoryStore.merge(['a', 'B'], 'b'), ['b', 'a']);
    });

    test('cắt còn tối đa 8 phần tử', () {
      final base = List.generate(8, (i) => 't$i');
      expect(SearchHistoryStore.merge(base, 'new'), [
        'new',
        ...List.generate(7, (i) => 't$i'),
      ]);
    });

    test('trim khoảng trắng hai đầu trước khi lưu', () {
      expect(SearchHistoryStore.merge(const [], '  Manga  '), ['Manga']);
    });
  });

  group('persist', () {
    test('add thêm mới nhất trước, dedupe, tối đa 8', () async {
      await store.add('One Piece');
      await store.add('Naruto');
      await store.add('one piece'); // dedupe case-insensitive → đẩy lên đầu
      expect(await store.history, ['one piece', 'Naruto']);

      for (var i = 0; i < 10; i++) {
        await store.add('t$i');
      }
      final h = await store.history;
      expect(h, hasLength(SearchHistoryStore.maxEntries));
      expect(h.first, 't9');
      expect(h.contains('t0'), isFalse);
    });

    test('removeAt gỡ đúng vị trí đã cho', () async {
      await store.add('a');
      await store.add('b');
      await store.add('c'); // ['c','b','a']
      await store.removeAt(1); // gỡ 'b'
      expect(await store.history, ['c', 'a']);
      // Chỉ số ngoài phạm vi → no-op, không ném.
      await store.removeAt(99);
      expect(await store.history, ['c', 'a']);
    });

    test('clear xoá toàn bộ lịch sử', () async {
      await store.add('a');
      await store.add('b');
      await store.clear();
      expect(await store.history, isEmpty);
    });
  });
}

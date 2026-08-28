import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/pages/reader/reader_chapter_cache.dart';

void main() {
  group('ReaderChapterCache', () {
    test('lưu và lấy lại chương đã cache kèm cờ offline', () {
      final cache = ReaderChapterCache();
      expect(cache.get('c1'), isNull);

      cache.put('c1', ['a', 'b'], offline: true);

      final hit = cache.get('c1');
      expect(hit, isNotNull);
      expect(hit!.pages, ['a', 'b']);
      expect(hit.offline, isTrue);
    });

    test('get đánh dấu chương là mới nhất (LRU)', () {
      final cache = ReaderChapterCache(capacity: 2);
      cache.put('c1', ['1'], offline: false);
      cache.put('c2', ['2'], offline: false);

      // Chạm c1 để nó thành mới nhất, rồi chèn c3 -> c2 bị đá ra ngoài.
      cache.get('c1');
      cache.put('c3', ['3'], offline: false);

      expect(cache.contains('c1'), isTrue);
      expect(cache.contains('c2'), isFalse);
      expect(cache.contains('c3'), isTrue);
    });

    test('put chương trùng id ghi đè mà không tốn thêm dung lượng', () {
      final cache = ReaderChapterCache(capacity: 2);
      cache.put('c1', ['old'], offline: true);
      cache.put('c1', ['new'], offline: false);
      cache.put('c2', ['2'], offline: false);

      expect(cache.get('c1')!.pages, ['new']);
      expect(cache.get('c1')!.offline, isFalse);
    });

    test('chương cũ nhất bị đá ra khi quá dung lượng', () {
      final cache = ReaderChapterCache(capacity: 3);
      for (var i = 0; i < 5; i++) {
        cache.put('c$i', ['$i'], offline: false);
      }
      expect(cache.contains('c0'), isFalse); // cũ nhất, đá trước
      expect(cache.contains('c4'), isTrue);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:me_truyen_tranh/services/ttl_cache.dart';

void main() {
  group('TtlCache', () {
    test(
      'trả lại dữ liệu cache, không gọi loader lần hai khi chưa hết hạn',
      () async {
        final cache = TtlCache<String, int>(ttl: const Duration(seconds: 60));
        var calls = 0;
        final value1 = await cache.get('a', () async => ++calls);
        final value2 = await cache.get('a', () async => ++calls);
        expect(value1, 1);
        expect(value2, 1);
        expect(calls, 1);
      },
    );

    test('gọi loader lại sau khi mục hết hạn', () async {
      var calls = 0;
      // TTL 0 giúp chắc chắn mục luôn hết hạn ở lần đọc sau.
      final expired = TtlCache<String, int>(ttl: Duration.zero);
      final v = await expired.get('a', () async => ++calls);
      final w = await expired.get('a', () async => ++calls);
      expect(v, 1);
      expect(w, 2);
    });

    test('invalidate xoá mục để nạp lại', () async {
      final cache = TtlCache<String, int>(ttl: const Duration(seconds: 60));
      var calls = 0;
      await cache.get('a', () async => ++calls);
      cache.invalidate('a');
      final v = await cache.get('a', () async => ++calls);
      expect(v, 2);
    });

    test('clear xoá toàn bộ, phân biệt theo key', () async {
      final cache = TtlCache<String, int>(ttl: const Duration(seconds: 60));
      var calls = 0;
      await cache.get('a', () async => ++calls);
      cache.clear();
      final v = await cache.get('a', () async => ++calls);
      expect(v, 2);
      expect(calls, 2);
    });
  });
}

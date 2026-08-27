import 'package:flutter_test/flutter_test.dart';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';

import 'support/manga_api_fixture.dart';

/// Cache danh sách truyện của `MangaApi`: `fetchManga` / `searchManga` phải
/// trả về dữ liệu trong vòng TTL mà không chạm lại backend, phân biệt theo bộ
/// lọc / từ khoá / trang, và bị xoá khi đổi nguồn hay ngôn ngữ (vì key không
/// gồm ngôn ngữ — không xoá thì đổi nguồn/lang vẫn ra danh sách cũ).
void main() {
  useCleanSourceState();

  /// Bộ lọc với sort/status/lang như nhau — cùng (lọc, trang) phải trùng cache.
  const filter = MangaFilter();

  test(
    'fetchManga: cùng (lọc, trang) trong TTL chỉ gọi backend một lần',
    () async {
      final backend = FakeBackend();
      final api = MangaApi(backends: {fallbackId: backend});

      await api.fetchManga(filter);
      await api.fetchManga(filter);

      expect(backend.listCount, 1, reason: 'lần hai phải lấy từ cache');
    },
  );

  test(
    'fetchManga: hai trang khác nhau của cùng lọc gọi backend riêng',
    () async {
      final backend = FakeBackend();
      final api = MangaApi(backends: {fallbackId: backend});

      await api.fetchManga(filter, page: 1);
      await api.fetchManga(filter, page: 2);

      expect(backend.mangaCalls, {
        'latestUpdated:all:vi:1': 1,
        'latestUpdated:all:vi:2': 1,
      }, reason: 'trang 1 và trang 2 không được trùng cache');
    },
  );

  test(
    'fetchManga: hai bộ lọc khác nhau cùng trang gọi backend riêng',
    () async {
      final backend = FakeBackend();
      final api = MangaApi(backends: {fallbackId: backend});
      const otherFilter = MangaFilter(
        sort: MangaSort.rating,
        status: MangaStatus.ongoing,
      );

      await api.fetchManga(filter);
      await api.fetchManga(otherFilter);

      expect(
        backend.mangaCalls,
        {'latestUpdated:all:vi:1': 1, 'rating:ongoing:vi:1': 1},
        reason: 'đổi lọc trên Home phải nạp lại, không dùng cache lọc cũ',
      );
    },
  );

  test(
    'searchManga: cùng từ khoá + trang trong TTL gọi backend một lần',
    () async {
      final backend = FakeBackend();
      final api = MangaApi(backends: {fallbackId: backend});

      await api.searchManga('naruto');
      await api.searchManga('naruto');

      expect(backend.searchCount, 1, reason: 'lần hai phải lấy từ cache');
    },
  );

  test('searchManga: từ khoá/trang khác nhau gọi backend riêng', () async {
    final backend = FakeBackend();
    final api = MangaApi(backends: {fallbackId: backend});

    await api.searchManga('naruto');
    await api.searchManga('naruto', page: 2);
    await api.searchManga('one-piece');

    expect(
      backend.searchCalls,
      {'naruto:1': 1, 'naruto:2': 1, 'one-piece:1': 1},
      reason: 'cache tìm kiếm phải phân biệt cả từ khoá lẫn trang',
    );
  });

  test(
    'đổi nguồn xoá cache danh sách: cùng (lọc, trang) gọi backend lại',
    () async {
      final fallback = FakeBackend();
      final other = FakeBackend();
      final api = MangaApi(
        backends: {fallbackId: fallback, otherSource.id: other},
      );

      await api.fetchManga(filter);
      await api.searchManga('naruto');
      expect(fallback.listCount + fallback.searchCount, 2);

      await api.switchSource(otherSource);

      await api.fetchManga(filter);
      await api.searchManga('naruto');
      expect(fallback.listCount, 1, reason: 'nguồn cũ không bị đụng tới nữa');
      expect(other.listCount, 1, reason: 'nguồn mới phải nạp lại danh sách');
      expect(other.searchCount, 1, reason: 'nguồn mới phải nạp lại tìm kiếm');
    },
  );

  test(
    'đổi ngôn ngữ xoá cache danh sách: cùng (lọc, trang) gọi backend lại',
    () async {
      final backend = FakeBackend();
      final api = MangaApi(backends: {fallbackId: backend});

      await api.fetchManga(filter);
      await api.searchManga('naruto');
      expect(backend.listCount + backend.searchCount, 2);

      api.setLang(MangaLang.en);
      await api.fetchManga(filter);
      await api.searchManga('naruto');

      expect(
        backend.listCount,
        2,
        reason: 'đổi ngôn ngữ phải nạp lại danh sách',
      );
      expect(
        backend.searchCount,
        2,
        reason: 'đổi ngôn ngữ phải nạp lại tìm kiếm',
      );
    },
  );
}

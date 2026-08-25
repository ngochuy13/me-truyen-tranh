import 'package:flutter_test/flutter_test.dart';

import 'package:me_truyen_tranh/services/manga_api.dart';

import 'support/manga_api_fixture.dart';

/// Bảng đăng ký backend của `MangaApi`: nguồn nào có backend, dựng lúc nào, và
/// chuyện gì xảy ra khi mở một nguồn không có backend. Bảng này sắp lên hàng
/// chục nguồn nên cả hai chiều đều phải có lưới: dựng sẵn cả bảng là trả giá
/// `http.Client` cho nguồn không ai mở, còn thiếu backend mà không ném là dữ
/// liệu lặng lẽ về từ nguồn khác trong khi UI hiện tên nguồn này.
void main() {
  useCleanSourceState();

  group('dựng backend', () {
    test('D1: chỉ dựng backend của nguồn được mở', () {
      final api = MangaApi();
      expect(api.builtBackendIds, {fallbackId});

      api.restoreSource(otherSource.id);
      api.restoreSource(fallbackId);

      expect(api.builtBackendIds, {fallbackId, otherSource.id});
    });

    /// D1 chỉ so *tập id* nên bỏ memo-hoá vẫn xanh: `_backend` dựng lại một
    /// `http.Client` mới mỗi lần truy cập mà tập id không đổi chút nào. Đếm số
    /// lần factory chạy mới gác đúng lời hứa "mỗi nguồn đúng một lần".
    test('D2: mỗi nguồn dựng đúng một lần dù chạm backend nhiều lần', () async {
      var built = 0;
      final api = MangaApi.withFactories({
        fallbackId: () {
          built++;
          return FakeBackend();
        },
      });
      expect(built, 1, reason: 'constructor đọc referer nên dựng lần đầu');

      expect(api.imageReferer, isNull);
      api.restoreSource(fallbackId);
      await api.fetchChapters('m1');
      await api.fetchMangaDetail('m2');

      expect(built, 1);
    });
  });

  group('nguồn thiếu backend', () {
    test('C1: báo lỗi có tên nguồn, không "Null check operator"', () async {
      final api = MangaApi(backends: {fallbackId: FakeBackend()});
      var notified = 0;
      api.sourceListenable.addListener(() => notified++);

      await expectLater(
        api.switchSource(otherSource),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains(otherSource.id),
          ),
        ),
      );

      // Ném từ *giữa* hàm (sau `_source.value = s`) để lại trạng thái nửa vời:
      // nguồn hiển thị đã nhảy sang nguồn hỏng, Home nạp lại theo listener,
      // trong khi lựa chọn chưa kịp ghi xuống. Chặn phải nằm ở đầu hàm.
      expect(api.source.id, fallbackId);
      expect(notified, 0, reason: 'không được bắn listener rồi mới ném');
    });

    /// Map tiêm vào mà thiếu nguồn fallback thì `MangaApi` vừa dựng xong đã trỏ
    /// vào một nguồn không có backend — assert ở constructor là chốt duy nhất.
    test(
      'C3: tiêm bảng backend thiếu nguồn fallback -> chặn ngay lúc dựng',
      () {
        expect(
          () => MangaApi(backends: {otherSource.id: FakeBackend()}),
          throwsA(isA<AssertionError>()),
        );
      },
    );
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/download/download_manager.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/source/image_headers.dart';

/// Mạng thật cho hai nguồn NetTruyen. Tách khỏi suite mặc định bằng tag `live`
/// (`dart_test.yaml`); chạy riêng:
/// `flutter test test/nettruyen_live_test.dart --tags live --run-skipped`.
///
/// Test offline không bao giờ bắt được 403 hotlink — CDN chỉ chặn khi có
/// request thật — nên chặng cuối ở đây là **tải một ảnh** bằng đúng header mà
/// app dùng (`downloadImageHeaders`), không phải chỉ parse HTML.
///
/// Cố ý **không** gọi `useCleanSourceState()`: nó dựng
/// `TestWidgetsFlutterBinding`, và binding đó ép mọi request HTTP trả 400 mà
/// không ra mạng — file này sẽ xanh/đỏ vì binding chứ không vì nguồn thật.
void main() {
  tearDown(() => ImageHeaders.instance.referer.value = null);

  /// Đi qua `MangaApi` chứ không dựng backend trần: đây cũng là lưới cho khâu
  /// đăng ký (id chưa đăng ký thì `restoreSource` lùi về fallback) và cho việc
  /// referer có thật sự tới `ImageHeaders` hay không.
  Future<void> runLive(String sourceId) async {
    const t = Duration(seconds: 30);
    final api = MangaApi()..restoreSource(sourceId);
    expect(api.source.id, sourceId, reason: 'nguồn chưa đăng ký backend');

    final list = await api.fetchManga(const MangaFilter()).timeout(t);
    expect(list, isNotEmpty, reason: 'danh sách rỗng — sai trang liệt kê?');
    final first = list.first;
    expect(first.id, isNotEmpty);
    expect(first.title, isNotEmpty);
    expect(first.coverUrl, startsWith('http'));

    final detail = await api.fetchMangaDetail(first.id).timeout(t);
    expect(detail.title, isNotEmpty);

    final chapters = await api.fetchChapters(first.id).timeout(t);
    expect(chapters, isNotEmpty, reason: 'chương rỗng');

    final pages = await api.fetchChapterPages(chapters.first.id).timeout(t);
    expect(pages, isNotEmpty, reason: 'trang rỗng');
    expect(pages.first, startsWith('http'));

    final headers = downloadImageHeaders();
    expect(
      headers['Referer'],
      'https://${api.source.host}/',
      reason: 'referer chéo nguồn cũng bị chặn — phải đúng origin đang đọc',
    );
    final img = await http
        .get(Uri.parse(pages.first), headers: headers)
        .timeout(t);
    expect(
      img.statusCode,
      200,
      reason:
          'ảnh ${pages.first} trả ${img.statusCode} với header $headers — '
          'thiếu/sai Referer là 403 và app chỉ hiện trang trắng',
    );
    expect(img.bodyBytes, isNotEmpty);
  }

  test(
    'live nettruyengg: danh sách → chi tiết → chương → tải được ảnh',
    () => runLive('nettruyengg'),
    timeout: const Timeout(Duration(seconds: 120)),
    tags: ['live'],
  );

  test(
    'live nettruyenar: danh sách → chi tiết → chương → tải được ảnh',
    () => runLive('nettruyenar'),
    timeout: const Timeout(Duration(seconds: 120)),
    tags: ['live'],
  );
}

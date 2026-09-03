import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/pages/detail_page.dart';
import 'package:me_truyen_tranh/pages/downloads_page.dart';
import 'package:me_truyen_tranh/pages/duplicates_page.dart';
import 'package:me_truyen_tranh/pages/home_page.dart';
import 'package:me_truyen_tranh/pages/library_page.dart';
import 'package:me_truyen_tranh/pages/package_page.dart';
import 'package:me_truyen_tranh/pages/plugins_page.dart';
import 'package:me_truyen_tranh/pages/reader_page.dart';
import 'package:me_truyen_tranh/pages/search_page.dart';
import 'package:me_truyen_tranh/pages/settings_page.dart';
import 'package:me_truyen_tranh/services/manga_api.dart';
import 'package:me_truyen_tranh/services/reader/reader_display.dart';
import 'package:me_truyen_tranh/services/storage/storage_settings.dart';
import 'package:me_truyen_tranh/services/storage/view_mode.dart';
import 'package:me_truyen_tranh/services/sync/sync_store.dart';
import 'package:me_truyen_tranh/services/truyenqq/truyenqq_source.dart';
import 'package:me_truyen_tranh/theme/app_theme.dart';

/// Smoke test cho TOÀN BỘ màn hình: mỗi màn phải dựng được ở cả hai theme và
/// cả hai bố cục (điện thoại hẹp / desktop rộng) mà không ném exception nào.
///
/// Đây là lưới an toàn cho đúng loại lỗi đã làm app đen màn trước đây:
/// `BoxConstraints forces an infinite width` và `RenderFlex overflowed` — cả
/// hai đều nổi lên qua `tester.takeException()`, nên chỉ dựng thôi cũng bắt
/// được. Bìa để `null` có chủ đích: `CachedNetworkImage` cần path_provider
/// (không có trong môi trường test), mà nhánh placeholder chiếm đúng chỗ như
/// ảnh thật nên bố cục vẫn được kiểm.
void main() {
  const phone = Size(390, 844);
  const desktop = Size(1440, 900);

  late Directory docs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    docs = await Directory.systemTemp.createTemp('screens_smoke_');
    // path_provider là plugin nền tảng, trong test không có bản cài đặt thật.
    // Giả lập để màn Cài đặt giải được thư mục lưu như lúc chạy thật.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => call.method == 'getApplicationDocumentsDirectory'
              ? docs.path
              : null,
        );
    // Singleton giữ thư mục của case trước, mà `effectiveRoot` thấy có sẵn là
    // trả luôn -> nạp lại để mỗi case đứng trên thư mục tạm của chính nó.
    await StorageSettings.instance.load();
    await SyncStore.instance.load();
  });

  tearDown(() async {
    if (await docs.exists()) await docs.delete(recursive: true);
  });

  /// Mọi request đều được trả bằng HTML dựng sẵn — không chạm mạng thật.
  MangaApi fakeApi() {
    // `http.Response(String, …)` mã hoá latin1 -> tiếng Việt ném "Contains
    // invalid characters". Trả bytes UTF-8 đúng như máy chủ thật.
    http.Response utf8Html(String html) =>
        http.Response.bytes(utf8.encode(html), 200);

    final client = MockClient((req) async {
      final path = req.url.path;
      if (path.contains('/frontend/search/search')) {
        return utf8Html(_searchHtml);
      }
      if (path.startsWith('/truyen-tranh/')) return utf8Html(_detailHtml);
      return utf8Html(_listHtml);
    });
    return MangaApi(backends: {'truyenqq': TruyenQQBackend(client: client)});
  }

  /// [inShell] = màn tab: trong app thật nó nằm trong `body` của Scaffold ở
  /// `_RootShell`, nên ListTile/InkWell mới có Material tổ tiên. Dựng trần là
  /// tái hiện sai môi trường. Detail/Reader tự có Scaffold nên để false.
  Future<void> pumpScreen(
    WidgetTester tester,
    Widget screen, {
    required Size size,
    required Brightness brightness,
    bool inShell = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: brightness == Brightness.dark
            ? AppTheme.dark()
            : AppTheme.light(),
        home: inShell ? Scaffold(body: screen) : screen,
      ),
    );
    // `pumpAndSettle` treo vì spinner quay vô hạn — bơm tay đủ để future của
    // `initState` hoàn tất rồi khung hình ổn định.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Chạy cùng một màn qua 4 tổ hợp (2 bố cục × 2 theme).
  void screenTest(
    String name,
    Widget Function(MangaApi api) build, {
    bool inShell = true,
  }) {
    for (final (label, size) in [('hẹp', phone), ('rộng', desktop)]) {
      for (final brightness in Brightness.values) {
        testWidgets('$name dựng được ($label, ${brightness.name})', (
          tester,
        ) async {
          await pumpScreen(
            tester,
            build(fakeApi()),
            size: size,
            brightness: brightness,
            inShell: inShell,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  screenTest('Tải truyện', (api) => DownloadsPage(api: api));
  screenTest('Mới cập nhật', (api) => HomePage(api: api));
  screenTest('Tìm kiếm', (api) => SearchPage(api: api));
  screenTest('Thư viện', (api) => LibraryPage(api: api));
  screenTest('Đóng gói', (api) => const PackagePage());
  screenTest('Ảnh trùng', (api) => const DuplicatesPage());
  screenTest('Plugin', (api) => PluginsPage(api: api));
  screenTest('Cài đặt', (api) => const SettingsPage());
  screenTest(
    'Chi tiết',
    (api) => DetailPage(api: api, mangaId: 'truyen-test-1'),
    inShell: false,
  );
  screenTest(
    'Đọc truyện',
    (api) => ReaderPage(
      api: api,
      manga: const Manga(id: 'truyen-test-1', title: 'Truyện Test'),
      chapters: const [
        Chapter(id: 'truyen-test-1/chap-1', title: 'Chương 1', number: '1'),
        Chapter(id: 'truyen-test-1/chap-2', title: 'Chương 2', number: '2'),
      ],
      initialIndex: 0,
    ),
    inShell: false,
  );

  // Bố cục danh sách là một nhánh dựng khác hẳn lưới bìa (SliverList + MangaTile
  // thay cho SliverGrid): lưới an toàn ở trên chỉ chạy nhánh mặc định, nên
  // nhánh này phải được dựng riêng — nếu không thì tràn ở đây không ai thấy.
  group('bố cục danh sách', () {
    setUp(() => ViewModeStore.instance.mode.value = MangaViewMode.list);
    tearDown(() => ViewModeStore.instance.mode.value = MangaViewMode.grid);

    for (final (label, size) in [('hẹp', phone), ('rộng', desktop)]) {
      testWidgets('Mới cập nhật dạng danh sách dựng được ($label)', (
        tester,
      ) async {
        await pumpScreen(
          tester,
          HomePage(api: fakeApi()),
          size: size,
          brightness: Brightness.dark,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('Thư viện dạng danh sách dựng được ($label)', (tester) async {
        await pumpScreen(
          tester,
          LibraryPage(api: fakeApi()),
          size: size,
          brightness: Brightness.dark,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  // Reader từng ném ArgumentError ngay trong `initState` khi danh sách chương
  // rỗng (`clamp(0, -1)`) — màn đỏ trước cả khi kịp báo "chưa có chương".
  testWidgets('Đọc truyện: chương rỗng thì báo, không ném', (tester) async {
    await pumpScreen(
      tester,
      ReaderPage(
        api: fakeApi(),
        manga: const Manga(id: 'x', title: 'Truyện Test'),
        chapters: const [],
        initialIndex: 0,
      ),
      size: phone,
      brightness: Brightness.light,
      inShell: false,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Truyện này chưa có chương nào.'), findsOneWidget);
  });

  testWidgets('Đọc truyện: mở bảng cài đặt hiển thị, chọn nền áp sống', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      ReaderPage(
        api: fakeApi(),
        manga: const Manga(id: 'x', title: 'Truyện Test'),
        chapters: const [Chapter(id: 'x/c1', title: 'Chương 1', number: '1')],
        initialIndex: 0,
      ),
      size: desktop,
      brightness: Brightness.light,
      inShell: false,
    );
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = desktop;
    tester.view.devicePixelRatio = 1.0;

    // Mở sheet qua nút cài đặt hiển thị trên thanh dưới.
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Màu nền'), findsOneWidget);
    expect(find.text('Khoảng cách trang'), findsOneWidget);
    expect(find.byIcon(Icons.tune), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Chọn nền "Kem" — dải đọc đổi nền ngay (áp sống). Bấm trực tiếp ô màu
    // kem bằng cách tìm Container có đúng màu nền đó.
    const cream = Color(0xFFE8E2D0);
    await tester.tap(
      find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).color == cream,
      ),
    );
    await tester.pump();
    expect(ReaderDisplayStore.instance.display.value.backgroundId, 'cream');
  });

  testWidgets('Cài đặt: hiện thư mục tải truyện, đổi được', (tester) async {
    await pumpScreen(
      tester,
      const SettingsPage(),
      size: desktop,
      brightness: Brightness.light,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Thư mục tải truyện'), findsOneWidget);

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, docs.path);
    expect(field.enabled, isTrue); // desktop thì sửa được
    // Có lối chọn thư mục và lối quay về mặc định.
    expect(find.byIcon(Icons.folder_open), findsOneWidget);
    expect(find.byIcon(Icons.restart_alt), findsOneWidget);
  });

  testWidgets('Mới cập nhật: hiện danh sách trả về từ nguồn', (tester) async {
    await pumpScreen(
      tester,
      HomePage(api: fakeApi()),
      size: desktop,
      brightness: Brightness.light,
    );
    expect(tester.takeException(), isNull);
    // Hero (card đầu) và lưới cùng hiện "Truyện Test 1" — dùng findsWidgets.
    expect(find.text('Truyện Test 1'), findsWidgets);
  });

  // Nguồn liệt kê chương mới nhất trước, nên `chapters.first` từng là chương
  // MỚI NHẤT: bấm "Đọc từ đầu" nhảy thẳng vào chương cuối.
  testWidgets(
    'Chi tiết: "Đọc từ đầu" mở chương 1, không phải chương mới nhất',
    (tester) async {
      await pumpScreen(
        tester,
        DetailPage(api: fakeApi(), mangaId: 'truyen-test-1'),
        size: desktop,
        brightness: Brightness.light,
        inShell: false,
      );
      // Danh sách đã chuẩn hoá về cũ -> mới: chương 1 nằm TRÊN chương 3.
      expect(
        tester.getTopLeft(find.text('Chương 1')).dy,
        lessThan(tester.getTopLeft(find.text('Chương 3')).dy),
      );

      await tester.tap(find.text('Đọc từ đầu'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Thanh dưới trình đọc cho biết đang ở chương thứ mấy. Mở nhầm chương mới
      // nhất thì đây là "Chương 3/3".
      expect(find.text('Chương 1/3'), findsOneWidget);
      // Nguồn trả title đã kèm "Chương" — không được nối tiền tố lần hai.
      expect(find.textContaining('Chương Chương'), findsNothing);
    },
  );

  testWidgets('Chi tiết: hiện tên truyện và danh sách chương', (tester) async {
    await pumpScreen(
      tester,
      DetailPage(api: fakeApi(), mangaId: 'truyen-test-1'),
      size: desktop,
      brightness: Brightness.light,
      inShell: false,
    );
    expect(tester.takeException(), isNull);
    // Màn rộng (desktop): title hiện cả ở appbar lẫn header → findsWidgets.
    expect(find.text('Truyện Chi Tiết'), findsWidgets);
    expect(find.text('Chương 3'), findsWidgets);
  });
}

/// Bìa để trống (không có thẻ `img`) — xem chú thích đầu file.
String get _listHtml =>
    '''
<html><body><ul class="list_grid grid">
${[for (var i = 1; i <= 6; i++) _listItem(i)].join()}
</ul></body></html>
''';

String _listItem(int i) =>
    '''
<li>
  <div class="book_avatar"></div>
  <div class="book_name"><h3>
    <a href="/truyen-tranh/truyen-test-$i" title="Truyện Test $i">Truyện Test $i</a>
  </h3></div>
  <div class="last_chapter"><a>Chương $i</a></div>
</li>
''';

const _searchHtml = '''
<html><body><ul>
  <li>
    <div class="search_avatar"></div>
    <a href="/truyen-tranh/truyen-test-1"><p class="name">Truyện Test 1</p></a>
  </li>
</ul></body></html>
''';

/// Chương xếp MỚI NHẤT TRƯỚC — đúng như TruyenQQ trả về, để test bắt được
/// việc "Đọc từ đầu" mở nhầm chương cuối.
///
/// Không có `div.page-chapter img` -> reader ra 0 trang: đủ để dựng thanh
/// điều khiển (chỗ từng crash vì width vô hạn) mà không tải ảnh mạng.
const _detailHtml = '''
<html><body>
  <h1 itemprop="name">Truyện Chi Tiết</h1>
  <div class="book_avatar"></div>
  <div class="detail-content"><p>Mô tả truyện dùng cho test.</p></div>
  <div class="works-chapter-item">
    <a href="/truyen-tranh/truyen-test-1/chap-3">Chương 3</a>
  </div>
  <div class="works-chapter-item">
    <a href="/truyen-tranh/truyen-test-1/chap-2">Chương 2</a>
  </div>
  <div class="works-chapter-item">
    <a href="/truyen-tranh/truyen-test-1/chap-1">Chương 1</a>
  </div>
  <div class="chapter_content"></div>
</body></html>
''';

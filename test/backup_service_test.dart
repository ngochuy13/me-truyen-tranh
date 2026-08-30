import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:me_truyen_tranh/models/chapter.dart';
import 'package:me_truyen_tranh/models/manga.dart';
import 'package:me_truyen_tranh/services/backup/backup_service.dart';
import 'package:me_truyen_tranh/services/source/manga_source.dart';
import 'package:me_truyen_tranh/services/storage/history_store.dart';
import 'package:me_truyen_tranh/services/storage/library_store.dart';
import 'package:me_truyen_tranh/services/storage/search_history_store.dart';
import 'package:me_truyen_tranh/services/theme_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    HistoryStore.instance.resetForTest();
    LibraryStore.instance.resetForTest();
    // Trả theme về mặc định hệ thống để test cô lập (singleton bền).
    ThemeStore.instance.mode.value = ThemeMode.system;
    // Giả lập path_provider về thư mục temp khỏi chạm đĩa thật.
    final tmp = await Directory.systemTemp.createTemp('backup_test_');
    final docs = '${tmp.path}${Platform.pathSeparator}docs';
    await Directory(docs).create(recursive: true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async =>
              call.method == 'getApplicationDocumentsDirectory' ? docs : null,
        );
  });

  Manga manga(String id) => Manga(id: id, title: 'Truyện $id');

  group('BackupService export', () {
    test('gói đủ readings + library + settings, có app tag', () async {
      final now = DateTime(2026, 8, 28, 10, 30);
      await HistoryStore.instance.load();
      await HistoryStore.instance.record(
        manga('m1'),
        Chapter(id: 'c1', number: '1'),
        0,
        3,
      );
      await LibraryStore.instance.load();
      await LibraryStore.instance.toggle(manga('m2'));
      await SearchHistoryStore.instance.add('one piece');

      final data = await BackupService().export();
      expect(data['app'], BackupService.appTag);
      expect(data['version'], BackupService.formatVersion);
      expect(data['readings'], isA<List>());
      expect((data['readings'] as List).length, 1);
      expect(data['library'], isA<List>());
      expect((data['library'] as List).length, 1);
      expect(data['settings'], isA<Map>());
      expect((data['settings'] as Map)['searchHistory'], contains('one piece'));
      expect(now, isNot(null));
    });

    test('fileNameFor có ngày để nhiều bản không đè nhau', () {
      final name = BackupService.fileNameFor(DateTime(2026, 8, 28, 9, 5));
      expect(name, 'metruyen-backup-20260828-0905.json');
    });
  });

  group('BackupService decode', () {
    test('chấp nhận file đúng app tag', () {
      final data = BackupService.decode(
        jsonEncode({'app': BackupService.appTag, 'version': 1}),
      );
      expect(data['app'], BackupService.appTag);
    });

    test('từ chối file không phải JSON', () {
      expect(
        () => BackupService.decode('không phải json'),
        throwsA(isA<BackupFormatException>()),
      );
    });

    test('từ chối file của app khác', () {
      expect(
        () => BackupService.decode(jsonEncode({'app': 'app.khac'})),
        throwsA(isA<BackupFormatException>()),
      );
    });

    test('từ chối file bản app mới hơn', () {
      expect(
        () => BackupService.decode(
          jsonEncode({
            'app': BackupService.appTag,
            'version': BackupService.formatVersion + 1,
          }),
        ),
        throwsA(isA<BackupFormatException>()),
      );
    });
  });

  group('BackupService import merge', () {
    test('nhập trộn tiến độ: giữ chương đọc xa nhất theo lastRead', () async {
      await HistoryStore.instance.load();
      // Máy này đang đọc m1 ở chương 1 (lastRead cũ).
      await HistoryStore.instance.record(
        manga('m1'),
        Chapter(id: 'c1', number: '1'),
        0,
        5,
      );

      final file = {
        'app': BackupService.appTag,
        'version': 1,
        'readings': [
          {
            'mangaId': 'm1',
            'mangaTitle': 'Truyện m1',
            'chapterId': 'c2',
            'chapterTitle': 'Chương 2',
            'chapterIndex': 1,
            'pageIndex': 2,
            'lastRead': DateTime.now()
                .add(const Duration(days: 1))
                .toIso8601String(), // mới hơn máy này
          },
          {
            'mangaId': 'm9',
            'mangaTitle': 'Truyện m9',
            'chapterId': 'c1',
            'chapterTitle': 'Chương 1',
            'chapterIndex': 0,
            'pageIndex': 0,
            'lastRead': DateTime.now().toIso8601String(),
          },
        ],
        'library': [],
        'settings': {},
      };

      final report = await BackupService().import(file);
      expect(report.readings, 2, reason: 'm1 đẩy tiến độ + m9 thêm mới');
      // m1 giờ là chương 2 (bản mới hơn thắng).
      final m1 = HistoryStore.instance.byId('m1')!;
      expect(m1.chapterId, 'c2');
      expect(HistoryStore.instance.byId('m9'), isNotNull);
    });

    test('nhập không đè tiến độ xa hơn của máy này', () async {
      await HistoryStore.instance.load();
      await HistoryStore.instance.record(
        manga('m1'),
        Chapter(id: 'c5', number: '5'),
        4,
        10,
      );
      final older = DateTime.now()
          .subtract(const Duration(days: 5))
          .toIso8601String();

      final file = {
        'app': BackupService.appTag,
        'version': 1,
        'readings': [
          {
            'mangaId': 'm1',
            'mangaTitle': 'Truyện m1',
            'chapterId': 'c2',
            'chapterTitle': 'Chương 2',
            'chapterIndex': 1,
            'pageIndex': 2,
            'lastRead': older,
          },
        ],
        'library': [],
        'settings': {},
      };

      await BackupService().import(file);
      // Máy này vẫn ở chương 5 — con cũ hơn không đè.
      expect(HistoryStore.instance.byId('m1')!.chapterId, 'c5');
    });

    test(
      'nhập gộp tủ truyện: thêm truyện mới, giữ nguyên truyện đã có',
      () async {
        await LibraryStore.instance.load();
        await LibraryStore.instance.toggle(manga('have'));
        final file = {
          'app': BackupService.appTag,
          'version': 1,
          'readings': [],
          'library': [manga('have').toStore(), manga('new').toStore()],
          'settings': {},
        };
        final report = await BackupService().import(file);
        expect(report.library, 1, reason: 'chỉ thêm truyện mới');
        expect(LibraryStore.instance.isFollowed('have'), isTrue);
        expect(LibraryStore.instance.isFollowed('new'), isTrue);
      },
    );

    test('nhập kèm restoreSettings đè theme + nguồn', () async {
      final file = {
        'app': BackupService.appTag,
        'version': 1,
        'readings': [],
        'library': [],
        'settings': {
          'theme': 'dark',
          'searchHistory': ['naruto'],
        },
      };
      SharedPreferences.setMockInitialValues({'theme_mode': 'light'});
      final report = await BackupService().import(file, restoreSettings: true);
      expect(report.settingsRestored, isTrue);
      expect(ThemeStore.instance.mode.value.name, 'dark');
      expect(await SearchHistoryStore.instance.history, contains('naruto'));
    });

    test('nhập không bật restoreSettings thì không đè cài đặt', () async {
      final file = {
        'app': BackupService.appTag,
        'version': 1,
        'readings': [],
        'library': [],
        'settings': {'theme': 'dark'},
      };
      final report = await BackupService().import(file);
      expect(report.settingsRestored, isFalse);
      expect(ThemeStore.instance.mode.value, ThemeMode.system);
    });
  });

  /// Nguồn chết là chết ở **mọi máy** — nên danh sách đã giấu đi theo đồng bộ
  /// (trộn kể cả khi không phục hồi cài đặt), khác với theme hay nguồn đang
  /// dùng. Cái khó nằm ở lượt *hiện lại*: trộn kiểu hợp hai tập thì máy kia sẽ
  /// giấu lại ở vòng sau và người dùng không bao giờ bỏ giấu được.
  group('đồng bộ nguồn đã giấu', () {
    Map<String, dynamic> pack(
      List<String> hidden, [
      Map<String, int> at = const {},
    ]) => {
      'app': BackupService.appTag,
      'version': 1,
      'readings': [],
      'library': [],
      'settings': {'hiddenSources': hidden, 'hiddenSourcesAt': at},
    };

    test('xuất mang theo danh sách đã giấu kèm dấu thời gian', () async {
      await HiddenSourceStore.setHidden('site-chet', true);
      final data = await BackupService().export();
      final settings = data['settings'] as Map<String, dynamic>;
      expect(settings['hiddenSources'], ['site-chet']);
      expect((settings['hiddenSourcesAt'] as Map)['site-chet'], greaterThan(0));
    });

    test(
      'nhập không phục hồi cài đặt vẫn nhận nguồn máy kia đã giấu',
      () async {
        final report = await BackupService().import(
          pack(['site-chet'], {'site-chet': 100}),
        );
        expect(report.hiddenSources, 1);
        expect(report.summary, contains('1 nguồn đã ẩn'));
        expect(await HiddenSourceStore.read(), {'site-chet'});
      },
    );

    test('hai máy giấu hai nguồn khác nhau thì giữ cả hai', () async {
      await HiddenSourceStore.setHidden('cua-toi', true);
      await BackupService().import(pack(['cua-may'], {'cua-may': 100}));
      expect(await HiddenSourceStore.read(), {'cua-toi', 'cua-may'});
    });

    test('vừa hiện lại ở máy này thì máy kia không giấu lại được', () async {
      await HiddenSourceStore.setHidden('site-chet', true);
      final hiddenAt = (await HiddenSourceStore.readStamps())['site-chet']!;
      await HiddenSourceStore.setHidden('site-chet', false);

      final report = await BackupService().import(
        pack(['site-chet'], {'site-chet': hiddenAt}),
      );
      expect(report.hiddenSources, 0);
      expect(await HiddenSourceStore.read(), isEmpty);
    });

    test('máy kia ra tay sau thì máy kia thắng', () async {
      await HiddenSourceStore.setHidden('site-chet', true);
      await HiddenSourceStore.setHidden('site-chet', false);
      final later = (await HiddenSourceStore.readStamps())['site-chet']! + 1000;

      await BackupService().import(pack(['site-chet'], {'site-chet': later}));
      expect(await HiddenSourceStore.read(), {'site-chet'});
    });

    test('gói của bản app cũ không lôi lại thứ vừa hiện lại', () async {
      await HiddenSourceStore.setHidden('site-chet', true);
      await HiddenSourceStore.setHidden('site-chet', false);
      await BackupService().import(pack(['site-chet']));
      expect(await HiddenSourceStore.read(), isEmpty);
    });

    test('trộn đi trộn lại cùng một gói không đổi gì thêm', () async {
      final file = pack(['site-chet'], {'site-chet': 100});
      expect((await BackupService().import(file)).hiddenSources, 1);
      expect((await BackupService().import(file)).hiddenSources, 0);
    });

    test('nhánh đè (restoreSettings) cũng đóng dấu cho vòng sau', () async {
      await HiddenSourceStore.setHidden('cua-toi', true);
      await BackupService().import(pack(['cua-may']), restoreSettings: true);
      expect(await HiddenSourceStore.read(), {'cua-may'});
      expect((await HiddenSourceStore.readStamps())['cua-may'], greaterThan(0));
    });
  });

  group('BackupReport summary', () {
    test('rỗng thì báo không có gì mới', () {
      const r = BackupReport(readings: 0, library: 0, settingsRestored: false);
      expect(r.isEmpty, isTrue);
      expect(r.summary, contains('Không có gì mới'));
    });

    test('có dữ liệu thì liệt kê', () {
      const r = BackupReport(readings: 2, library: 1, settingsRestored: true);
      expect(r.summary, contains('2 truyện đã đọc'));
      expect(r.summary, contains('1 truyện thêm vào tủ'));
      expect(r.summary, contains('cài đặt'));
    });
  });
}

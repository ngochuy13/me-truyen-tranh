import 'dart:convert';
import 'dart:io';

import 'package:me_truyen_tranh/models/api_types.dart';
import 'package:me_truyen_tranh/services/mangadex/mangadex_source.dart';

/// Kéo TOÀN BỘ danh sách truyện từ MangaDex và lưu ra JSON.
/// Cách dùng: dart run tool/export_manga.dart [vi|en|all] [output.json]
Future<void> main(List<String> args) async {
  final lang = args.isNotEmpty
      ? switch (args[0]) {
          'en' => MangaLang.en,
          'all' => MangaLang.both,
          _ => MangaLang.vi,
        }
      : MangaLang.vi;
  final out = args.length > 1 ? args[1] : 'manga_full_list.json';

  final api = MangadexBackend();
  api.setLang(lang);
  final filter = MangaFilter(lang: lang);

  const batch = 100;
  final items = <Map<String, dynamic>>[];
  var page = 1;
  var emptyBatches = 0;

  stdout.writeln('Đang kéo full list (ngôn ngữ: ${lang.label})…');
  while (emptyBatches < 2 && items.length < 20000) {
    List<dynamic> list;
    try {
      list = await api.fetchManga(filter, page: page, limit: batch);
    } on ApiException catch (e) {
      stdout.writeln('  ⚠ dừng sớm: ${e.message}');
      break;
    }
    if (list.isEmpty) {
      emptyBatches++;
    } else {
      emptyBatches = 0;
      for (final m in list) {
        items.add({
          'id': m.id,
          'title': m.title,
          'status': m.status,
          'year': m.year,
          'authors': m.authors,
          'genres': m.genres,
          'cover': m.coverUrl,
          'rating': m.rating,
        });
      }
      stdout.writeln('  lấy ${items.length}…');
    }
    page++;
    await Future.delayed(const Duration(milliseconds: 250)); // tránh rate-limit
  }

  final file = File(out);
  await file.writeAsString(
    jsonEncode({
      'source': 'MangaDex',
      'language': lang.label,
      'generatedAt': DateTime.now().toIso8601String(),
      'count': items.length,
      'items': items,
    }),
  );
  stdout.writeln('✅ Xong: ${items.length} truyện → ${file.path}');
}

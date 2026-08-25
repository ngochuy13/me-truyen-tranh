import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../services/download/download_manager.dart';
import '../theme/tokens.dart';
import '../widgets/status_views.dart';

/// Màn Đóng gói — xuất chương đã tải thành file CBZ (zip ảnh).
class PackagePage extends StatefulWidget {
  const PackagePage({super.key});

  @override
  State<PackagePage> createState() => _PackagePageState();
}

class _PackagePageState extends State<PackagePage> {
  List<DownloadedChapter>? _chapters;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await DownloadManager.instance.downloadedChapters();
    if (!mounted) return;
    setState(() => _chapters = list);
  }

  String _sanitize(String s) =>
      s.replaceAll(RegExp(r'[\\/:*?"<>|]'), '').trim();

  Future<void> _export(DownloadedChapter ch) async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/exported');
      if (!await dir.exists()) await dir.create(recursive: true);
      final filename =
          '${_sanitize(ch.mangaTitle)}-${_sanitize(ch.chapterTitle)}'
              .replaceAll(' ', '_');
      final out = File('${dir.path}/$filename.cbz');
      final archive = Archive();
      for (var i = 0; i < ch.pages.length; i++) {
        final bytes = await File(ch.pages[i]).readAsBytes();
        archive.addFile(ArchiveFile('$i.jpg', bytes.length, bytes));
      }
      final data = ZipEncoder().encode(archive);
      await out.writeAsBytes(data, flush: true);
      if (!mounted) return;
      _message = 'Đã xuất ${ch.pageCount} trang → ${out.path}';
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      _message = 'Xuất lỗi: $e';
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final chapters = _chapters;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.page),
        children: [
          Text('Đóng gói', style: theme.textTheme.headlineSmall),
          Text(
            'Xuất chương đã tải thành file CBZ (zip ảnh).',
            style: theme.textTheme.bodyMedium?.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: AppSpace.loose),
          if (chapters == null)
            const Padding(
              padding: EdgeInsets.all(AppSpace.section),
              child: LoadingView(),
            )
          else if (chapters.isEmpty)
            const EmptyView(
              icon: Icons.inventory_2_outlined,
              message: 'Chưa có chương nào được tải để đóng gói.',
              hint: 'Vào chi tiết truyện và tải một chương trước.',
            )
          else
            ...chapters.map(
              (ch) => _PackTile(chapter: ch, onExport: () => _export(ch)),
            ),
          if (_message != null) ...[
            const SizedBox(height: AppSpace.loose),
            Text(
              _message!,
              style: theme.textTheme.bodySmall?.copyWith(color: p.online),
            ),
          ],
        ],
      ),
    );
  }
}

class _PackTile extends StatelessWidget {
  final DownloadedChapter chapter;
  final VoidCallback onExport;
  const _PackTile({required this.chapter, required this.onExport});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.normal),
      padding: const EdgeInsets.all(AppSpace.normal),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(AppControl.radius),
        border: Border.all(color: p.divider),
      ),
      child: Row(
        children: [
          Icon(Icons.menu_book_outlined, color: p.accentOnSurface),
          const SizedBox(width: AppSpace.normal),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  chapter.mangaTitle,
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Chương ${chapter.chapterTitle} · ${chapter.pageCount} trang',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: onExport,
            icon: const Icon(Icons.archive_outlined, size: 18),
            label: const Text('Xuất CBZ'),
          ),
        ],
      ),
    );
  }
}

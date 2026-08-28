import 'dart:async';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';

import '../services/download/download_manager.dart';
import '../services/storage/persist.dart';
import '../theme/tokens.dart';
import '../widgets/glass_card.dart';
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

  /// Dồn nén nhiều listener callback từ DownloadManager (mỗi trang tải xong
  /// đều notify) thành một lần `_load`. _load gọi `downloadedChapters()` →
  /// `localPages()` list đĩa đồng bộ theo từng chương, nặng — chạy mỗi trang
  /// là UI đứng đơ. Rót ~300ms/lần là đủ: download đang bùng nổ thì gộp lại.
  Timer? _reloadDebounce;

  /// Chương đang xuất CBZ (hoá đơn theo `DownloadedChapter` không có id ổn
  /// định — dùng key manga:chapter). Khoá nút tương ứng để không bấm chồng
  /// hai lần xuất cùng một chương.
  String? _exporting;

  @override
  void initState() {
    super.initState();
    // Màn này sống trong IndexedStack (không dựng lại khi quay tab), nên tải
    // một lần trong initState là danh sách đứng im dù người dùng vừa tải thêm
    // chương ở màn khác — nghe manifest thay vì chỉ đọc một phát.
    DownloadManager.instance.addListener(_onDownloadChanged);
    _load();
  }

  @override
  void dispose() {
    DownloadManager.instance.removeListener(_load);
    _reloadDebounce?.cancel();
    super.dispose();
  }

  /// Gọi qua `addListener` — debounce để không reload danh sách sau mỗi
  /// notify tiến độ (mỗi trang tải xong). Lần _load đầu qua initState vẫn chạy
  /// thẳng, không cần debounce.
  void _onDownloadChanged() {
    _reloadDebounce?.cancel();
    _reloadDebounce = Timer(_reloadDebounceDelay, _load);
  }

  static const Duration _reloadDebounceDelay = Duration(milliseconds: 300);

  Future<void> _load() async {
    final list = await DownloadManager.instance.downloadedChapters();
    if (!mounted) return;
    setState(() => _chapters = list);
  }

  String _sanitize(String s) =>
      s.replaceAll(RegExp(r'[\\/:*?"<>|]'), '').trim();

  Future<void> _export(DownloadedChapter ch) async {
    final key = '${ch.mangaId}:${ch.chapterId}';
    if (_exporting != null) return;
    setState(() => _exporting = key);
    try {
      final dir = await PersistFile.exportRoot();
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
    } finally {
      if (mounted) setState(() => _exporting = null);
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
              (ch) => _PackTile(
                chapter: ch,
                busy: _exporting == '${ch.mangaId}:${ch.chapterId}',
                // Khi đang xuất một chương, khoá nút mọi tile — gói 2-3 chương
                // cùng lúc là hai luồng đọc file/ghi zip chồng đè đĩa.
                onExport: _exporting == null ? () => _export(ch) : null,
              ),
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
  final bool busy;
  final VoidCallback? onExport;
  const _PackTile({
    required this.chapter,
    required this.busy,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.normal),
      child: GlassCard(
        padding: const EdgeInsets.all(AppSpace.normal),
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
            const SizedBox(width: AppSpace.normal),
            // Button trong Row của GlassCard không bị chặn bề rộng → w=Infinity
            // nổ layout. Giới hạn width để button tự định cỡ đúng.
            SizedBox(
              width: 132,
              child: OutlinedButton.icon(
                onPressed: onExport,
                icon: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.archive_outlined, size: 18),
                label: Text(busy ? 'Đang xuất…' : 'Xuất CBZ'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.normal,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

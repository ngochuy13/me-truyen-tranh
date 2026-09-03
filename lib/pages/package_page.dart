import 'dart:async';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/download/download_manager.dart';
import '../services/storage/persist.dart';
import '../theme/tokens.dart';
import '../utils/responsive.dart';
import '../widgets/glass_card.dart';
import '../widgets/section_header.dart';
import '../widgets/skeleton.dart';
import '../widgets/status_views.dart';

/// Màn Đóng gói — xuất chương đã tải thành file CBZ (zip ảnh).
class PackagePage extends StatefulWidget {
  /// Đường thoát khi chưa có chương nào để gói: sang tab duyệt truyện.
  final VoidCallback? onExplore;

  const PackagePage({super.key, this.onExplore});

  @override
  State<PackagePage> createState() => _PackagePageState();
}

class _PackagePageState extends State<PackagePage> {
  List<DownloadedChapter>? _chapters;

  /// Dồn nén nhiều listener callback từ DownloadManager (mỗi trang tải xong
  /// đều notify) thành một lần `_load`. _load gọi `downloadedChapters()` →
  /// `localPages()` list đĩa đồng bộ theo từng chương, nặng — chạy mỗi trang
  /// là UI đứng đơ. Rót ~300ms/lần là đủ: download đang bùng nổ thì gộp lại.
  Timer? _reloadDebounce;

  /// Chương đang xuất CBZ (hoá đơn theo `DownloadedChapter` không có id ổn
  /// định — dùng key manga:chapter). Khoá nút tương ứng để không bấm chồng
  /// hai lần xuất cùng một chương.
  String? _exporting;

  final TextEditingController _search = TextEditingController();
  String _query = '';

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
    // Phải gỡ ĐÚNG hàm đã đăng ký: trước đây gỡ `_load` trong khi đăng ký
    // `_onDownloadChanged`, nên listener ở lại vĩnh viễn trong DownloadManager
    // (singleton) và setState gọi lên một State đã chết.
    DownloadManager.instance.removeListener(_onDownloadChanged);
    _reloadDebounce?.cancel();
    _search.dispose();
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

  /// Chương khớp ô tìm — lọc theo cả tên truyện lẫn tên chương vì người dùng
  /// gõ cái nào cũng có lý.
  List<DownloadedChapter> _filtered(List<DownloadedChapter> all) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all
        .where(
          (c) =>
              c.mangaTitle.toLowerCase().contains(q) ||
              c.chapterTitle.toLowerCase().contains(q),
        )
        .toList();
  }

  Future<void> _export(DownloadedChapter ch) async {
    final key = '${ch.mangaId}:${ch.chapterId}';
    if (_exporting != null) return;
    setState(() => _exporting = key);
    final messenger = ScaffoldMessenger.of(context);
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
      // Trước đây kết quả là một dòng chữ dưới đáy danh sách — xuất xong ở đầu
      // danh sách dài thì chẳng ai thấy. Báo tại chỗ, kèm cách lấy đường dẫn:
      // biết file nằm đâu mà không copy được thì cũng như không.
      messenger.showSnackBar(
        SnackBar(
          content: Text('Đã xuất ${ch.pageCount} trang → ${out.path}'),
          action: SnackBarAction(
            label: 'Chép đường dẫn',
            onPressed: () => Clipboard.setData(ClipboardData(text: out.path)),
          ),
          duration: const Duration(seconds: 6),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Xuất lỗi: $e'),
          action: SnackBarAction(
            label: 'Thử lại',
            onPressed: () => _export(ch),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = null);
    }
  }

  /// Lề ngang: desktop thoáng, điện thoại sát mép hơn.
  double _gutter(BuildContext context) =>
      Breakpoints.isWide(context) ? AppSpace.page : AppSpace.loose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final all = _chapters;
    final gutter = _gutter(context);
    final shown = all == null ? const <DownloadedChapter>[] : _filtered(all);
    return SafeArea(
      child: ContentWidth(
        maxWidth: 900,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            gutter,
            AppSpace.loose,
            gutter,
            AppSpace.page,
          ),
          children: [
            Text('Đóng gói', style: theme.textTheme.headlineSmall),
            Text(
              'Xuất chương đã tải thành file CBZ (zip ảnh).',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpace.loose),
            if (all == null)
              const _PackSkeleton()
            else if (all.isEmpty)
              EmptyView(
                icon: Icons.inventory_2_outlined,
                message: 'Chưa có chương nào được tải để đóng gói.',
                hint: 'Vào chi tiết truyện và tải một chương trước.',
                action: widget.onExplore == null
                    ? null
                    : FilledButton.tonalIcon(
                        onPressed: widget.onExplore,
                        icon: const Icon(Icons.explore_outlined),
                        label: const Text('Tìm truyện để tải'),
                      ),
              )
            else ...[
              // Tải cả bộ về là danh sách này dài hàng trăm dòng; không có ô
              // tìm thì muốn gói lại đúng một chương phải cuộn mỏi tay.
              if (all.length > 6) ...[
                TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Lọc theo tên truyện hoặc chương…',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Xoá từ khoá',
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
                const SizedBox(height: AppSpace.loose),
              ],
              SectionHeader(
                title: 'Chương đã tải',
                trailingText: _query.isEmpty
                    ? '${all.length} chương'
                    : '${shown.length}/${all.length}',
              ),
              if (shown.isEmpty)
                EmptyView(
                  icon: Icons.search_off,
                  message: 'Không có chương nào khớp "$_query".',
                  action: FilledButton.tonalIcon(
                    onPressed: () {
                      _search.clear();
                      setState(() => _query = '');
                    },
                    icon: const Icon(Icons.close),
                    label: const Text('Xoá từ khoá'),
                  ),
                )
              else
                ...shown.map(
                  (ch) => _PackTile(
                    chapter: ch,
                    busy: _exporting == '${ch.mangaId}:${ch.chapterId}',
                    // Khi đang xuất một chương, khoá nút mọi tile — gói 2-3
                    // chương cùng lúc là hai luồng đọc file/ghi zip chồng đè
                    // đĩa.
                    onExport: _exporting == null ? () => _export(ch) : null,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Khung lúc đang quét đĩa tìm chương đã tải — dáng đúng bằng `_PackTile`.
class _PackSkeleton extends StatelessWidget {
  const _PackSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < 4; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpace.normal),
            child: SkeletonBox(
              height: 64,
              borderRadius: BorderRadius.all(
                Radius.circular(AppControl.cardRadius),
              ),
            ),
          ),
      ],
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
    // Trên điện thoại nút chữ 132px ăn hơn một phần ba bề ngang, tên truyện
    // còn lại vài chữ rồi "…". Hẹp thì nút thu về đúng cái icon.
    final compact = !Breakpoints.isWide(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.normal),
      child: GlassCard(
        padding: const EdgeInsets.all(AppSpace.normal),
        child: Row(
          children: [
            Icon(Icons.menu_book_outlined, color: p.accentOnSurface),
            const SizedBox(width: AppSpace.normal),
            Expanded(
              child: Semantics(
                label:
                    '${chapter.mangaTitle}, chương ${chapter.chapterTitle}, '
                    '${chapter.pageCount} trang',
                excludeSemantics: true,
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpace.normal),
            if (compact)
              IconButton.outlined(
                tooltip: busy ? 'Đang xuất…' : 'Xuất CBZ',
                onPressed: onExport,
                icon: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.archive_outlined, size: 18),
              )
            else
              // Button trong Row của GlassCard không bị chặn bề rộng →
              // w=Infinity nổ layout. Giới hạn width để button tự định cỡ đúng.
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

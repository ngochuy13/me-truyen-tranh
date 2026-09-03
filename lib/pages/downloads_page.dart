import 'package:flutter/material.dart';

import '../models/chapter.dart';
import '../models/manga.dart';
import '../services/download/download_manager.dart';
import '../services/manga_api.dart';
import '../theme/tokens.dart';
import '../utils/responsive.dart';
import '../widgets/glass_card.dart';
import '../widgets/manga_cover.dart';
import '../widgets/pill_choice.dart';
import '../widgets/status_views.dart';
import 'reader_page.dart';

/// Lọc hàng đợi theo trạng thái.
enum _TaskFilter {
  all('Tất cả'),
  active('Đang tải'),
  error('Lỗi'),
  done('Đã xong');

  final String label;
  const _TaskFilter(this.label);

  bool matches(DownloadTask t) => switch (this) {
    _TaskFilter.all => true,
    _TaskFilter.active =>
      t.status == DownloadStatus.queued ||
          t.status == DownloadStatus.downloading,
    _TaskFilter.error => t.status == DownloadStatus.error,
    _TaskFilter.done => t.status == DownloadStatus.done,
  };
}

class DownloadsPage extends StatefulWidget {
  final MangaApi api;

  /// Đường thoát khi chưa tải gì: đưa sang tab duyệt truyện.
  final VoidCallback? onExplore;

  const DownloadsPage({super.key, required this.api, this.onExplore});

  @override
  State<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends State<DownloadsPage> {
  _TaskFilter _filter = _TaskFilter.all;

  /// Các chương đang lấy lại danh sách trang để thử tải lại — chặn bấm hai lần
  /// và cho nút một trạng thái "đang làm" thay vì im lìm.
  final Set<String> _retrying = {};

  /// Lề ngang: desktop thoáng, điện thoại sát mép hơn.
  double _gutter(BuildContext context) =>
      Breakpoints.isWide(context) ? AppSpace.page : AppSpace.loose;

  /// Mở trình đọc cho [task] — gần hết nút là "Đọc offline", nên ưu tiên tải
  /// danh sách chương từ máy (đâu cần mạng) rồi mới nhờ API khi thiếu.
  ///
  /// Manifest chia sẻ `key` (`mangaId:chapterId`) với `DownloadedChapter` của
  /// `downloadedChapters()`, nên phương án ngoại tuyến cho đủ id/title để
  /// ReaderPage dựng, không phải chờ fetch `chapters`.
  Future<void> _open(DownloadTask task) async {
    final dm = DownloadManager.instance;
    var chapters = <Chapter>[];
    // Đã tải xong => danh sách chương nằm sẵn trong manifest; đọc local là
    // đúng tinh thần "offline", không phụ thuộc mạng chỉ để lấy index.
    final downloaded = await dm.downloadedChapters();
    final match = downloaded
        .where(
          (d) => d.mangaId == task.mangaId && d.chapterId == task.chapterId,
        )
        .toList();
    if (match.isNotEmpty) {
      chapters = [
        Chapter(id: match.first.chapterId, title: match.first.chapterTitle),
      ];
    } else if (task.status == DownloadStatus.done) {
      // Manifest nhất quán nhưng page này chưa kịp cập nhật (tick mới từ
      // `notifyListeners`) — quay về API để chắc chắn mở đúng chương.
      try {
        chapters = await widget.api.fetchChapters(task.mangaId);
      } catch (_) {
        chapters = <Chapter>[];
      }
    }
    if (chapters.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tìm thấy chương này trong máy.')),
      );
      return;
    }
    final manga = Manga(
      id: task.mangaId,
      title: task.mangaTitle,
      coverUrl: task.coverUrl,
    );
    // Chương offline là chương duy nhất trong danh sách (index 0); khi rơi về
    // nhánh API thì tìm theo id, không khớp thì mở chương đầu cho đỡ cụt.
    final found = chapters.indexWhere((c) => c.id == task.chapterId);
    final idx = match.isNotEmpty ? 0 : (found < 0 ? 0 : found);
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderPage(
          api: widget.api,
          manga: manga,
          chapters: chapters,
          initialIndex: idx,
        ),
      ),
    );
  }

  /// Tải lại một chương lỗi. Danh sách trang cũ đã bị dọn khi task kết thúc nên
  /// phải lấy lại từ nguồn — lỗi ở bước này báo tại chỗ, task vẫn nằm nguyên
  /// để bấm thử lại lần nữa.
  Future<void> _retry(DownloadTask task) async {
    if (_retrying.contains(task.key)) return;
    setState(() => _retrying.add(task.key));
    final messenger = ScaffoldMessenger.of(context);
    try {
      final pages = await widget.api.fetchChapterPages(task.chapterId);
      if (pages.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Chương này không còn trang nào.')),
        );
        return;
      }
      await DownloadManager.instance.retry(task.mangaId, task.chapterId, pages);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Vẫn chưa tải lại được: $e')),
      );
    } finally {
      if (mounted) setState(() => _retrying.remove(task.key));
    }
  }

  /// Xoá task khỏi màn Tải xuống. Task `done` là xoá file ảnh thật trên đĩa
  /// (không hoàn tác được) nên hỏi xác nhận trước; queued/downloading/error
  /// chỉ là bỏ khỏi hàng đợi (file dở/không có) nên xoá thẳng.
  Future<void> _remove(DownloadTask task) async {
    if (task.status == DownloadStatus.done) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Xoá chương đã tải?'),
          content: Text(
            'Chương ${task.chapterTitle} của "${task.mangaTitle}" sẽ bị xoá '
            'khỏi máy, không hoàn tác được. Truyện vẫn đọc online được.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Huỷ'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Xoá'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (!mounted) return;
    await DownloadManager.instance.remove(task.mangaId, task.chapterId);
  }

  /// Dọn các mục đã xong khỏi danh sách (file vẫn còn). Có hoàn tác thì tốt
  /// hơn, nhưng ở đây không mất gì thật nên chỉ cần nói rõ file còn nguyên.
  void _clearFinished() {
    final n = DownloadManager.instance.clearFinished();
    if (n == 0 || !mounted) return;
    setState(() {
      // Đang lọc "Đã xong" mà dọn sạch thì màn còn lại một danh sách rỗng khó
      // hiểu — quay về "Tất cả".
      if (_filter == _TaskFilter.done) _filter = _TaskFilter.all;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã dọn $n mục khỏi danh sách. File vẫn còn.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gutter = _gutter(context);
    return SafeArea(
      child: ListenableBuilder(
        listenable: DownloadManager.instance,
        builder: (context, _) {
          final tasks = DownloadManager.instance.tasks;
          final counts = {
            for (final f in _TaskFilter.values)
              f: tasks.where(f.matches).length,
          };
          final shown = tasks.where(_filter.matches).toList();
          return ContentWidth(
            maxWidth: 900,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    gutter,
                    AppSpace.loose,
                    gutter,
                    0,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tải xuống',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            if (tasks.isNotEmpty)
                              Text(
                                _summary(counts),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: context.palette.textFaint,
                                    ),
                              ),
                          ],
                        ),
                      ),
                      if ((counts[_TaskFilter.done] ?? 0) > 0)
                        TextButton.icon(
                          onPressed: _clearFinished,
                          icon: const Icon(Icons.playlist_remove, size: 18),
                          label: const Text('Dọn mục xong'),
                        ),
                    ],
                  ),
                ),
                if (tasks.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.normal),
                  // Hàng đợi vài chục chương thì "chương nào lỗi" là câu hỏi
                  // đầu tiên — lọc sẵn thay vì bắt cuộn tìm dòng chữ đỏ.
                  PillBar(
                    padding: EdgeInsets.symmetric(horizontal: gutter),
                    children: [
                      for (final f in _TaskFilter.values)
                        if (f == _TaskFilter.all || (counts[f] ?? 0) > 0)
                          PillChoice(
                            label: '${f.label} (${counts[f]})',
                            selected: _filter == f,
                            onTap: _filter == f
                                ? null
                                : () => setState(() => _filter = f),
                          ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpace.normal),
                Expanded(child: _buildList(tasks, shown, gutter)),
              ],
            ),
          );
        },
      ),
    );
  }

  String _summary(Map<_TaskFilter, int> counts) {
    final parts = <String>[
      if ((counts[_TaskFilter.active] ?? 0) > 0)
        '${counts[_TaskFilter.active]} đang tải',
      if ((counts[_TaskFilter.error] ?? 0) > 0)
        '${counts[_TaskFilter.error]} lỗi',
      if ((counts[_TaskFilter.done] ?? 0) > 0)
        '${counts[_TaskFilter.done]} đã xong',
    ];
    return parts.isEmpty ? 'Hàng đợi trống' : parts.join(' · ');
  }

  Widget _buildList(
    List<DownloadTask> tasks,
    List<DownloadTask> shown,
    double gutter,
  ) {
    if (tasks.isEmpty) {
      return EmptyView(
        icon: Icons.download_outlined,
        message: 'Chưa có chương nào đang tải.',
        hint: 'Vào chi tiết truyện và bấm nút tải để đọc khi mất mạng.',
        action: widget.onExplore == null
            ? null
            : FilledButton.tonalIcon(
                onPressed: widget.onExplore,
                icon: const Icon(Icons.explore_outlined),
                label: const Text('Tìm truyện để tải'),
              ),
      );
    }
    if (shown.isEmpty) {
      return EmptyView(
        icon: Icons.filter_alt_off_outlined,
        message: 'Không có mục nào ở trạng thái "${_filter.label}".',
        action: FilledButton.tonalIcon(
          onPressed: () => setState(() => _filter = _TaskFilter.all),
          icon: const Icon(Icons.restart_alt_rounded),
          label: const Text('Xem tất cả'),
        ),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(gutter, 0, gutter, AppSpace.page),
      itemCount: shown.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.tight),
      itemBuilder: (context, i) => _TaskTile(
        task: shown[i],
        retrying: _retrying.contains(shown[i].key),
        onRead: () => _open(shown[i]),
        onRetry: () => _retry(shown[i]),
        onRemove: () => _remove(shown[i]),
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  final DownloadTask task;
  final bool retrying;
  final VoidCallback onRead;
  final VoidCallback onRetry;
  final VoidCallback onRemove;
  const _TaskTile({
    required this.task,
    required this.retrying,
    required this.onRead,
    required this.onRetry,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = task.total == 0 ? null : task.progress / task.total;
    final done = task.status == DownloadStatus.done;

    return GlassCard(
      padding: const EdgeInsets.all(AppSpace.normal),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            height: 54,
            child: MangaCover(url: task.coverUrl),
          ),
          const SizedBox(width: AppSpace.normal),
          Expanded(
            // Một dòng = một chương; đọc rời từng mẩu ("Chương 12", "Lỗi:…")
            // thì không biết của truyện nào.
            child: Semantics(
              label: '${task.mangaTitle}, chương ${task.chapterTitle}',
              value: _statusLabel(task),
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.mangaTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Chương ${task.chapterTitle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpace.tight),
                  _StatusBar(task: task, progress: progress),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpace.tight),
          if (done)
            IconButton(
              tooltip: 'Đọc offline',
              icon: const Icon(Icons.play_circle_outline),
              onPressed: onRead,
            ),
          // Chương lỗi trước đây chỉ còn nước xoá rồi mò lại vào chi tiết
          // truyện để tải — nút thử lại ngay tại dòng là đường ngắn nhất.
          if (task.status == DownloadStatus.error)
            IconButton(
              tooltip: 'Thử tải lại',
              icon: retrying
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
              onPressed: retrying ? null : onRetry,
            ),
          IconButton(
            tooltip: done ? 'Xoá khỏi máy' : 'Bỏ khỏi hàng đợi',
            icon: const Icon(Icons.delete_outline),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

/// Câu mô tả trạng thái, dùng chung cho phần nhìn và phần đọc màn hình.
String _statusLabel(DownloadTask task) => switch (task.status) {
  DownloadStatus.queued => 'Đang chờ',
  DownloadStatus.downloading => '${task.progress}/${task.total} trang',
  DownloadStatus.error => 'Lỗi: ${task.error ?? 'unknown'}',
  DownloadStatus.done => 'Đã tải ${task.total} trang',
};

class _StatusBar extends StatelessWidget {
  final DownloadTask task;

  /// null = chưa biết tổng số trang -> thanh chạy vô định thay vì đứng im ở 0.
  final double? progress;
  const _StatusBar({required this.task, required this.progress});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final color = switch (task.status) {
      DownloadStatus.queued => p.textFaint,
      DownloadStatus.downloading => p.accentOnSurface,
      DownloadStatus.error => p.warn,
      DownloadStatus.done => p.online,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _statusLabel(task),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(color: color),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 5,
            backgroundColor: p.divider,
            // Xong thì thanh phải xanh như dòng chữ, không để nguyên màu accent
            // "đang chạy" — nhìn lướt tưởng vẫn đang tải.
            color: task.status == DownloadStatus.done ? p.online : null,
          ),
        ),
      ],
    );
  }
}

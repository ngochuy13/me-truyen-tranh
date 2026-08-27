import 'package:flutter/material.dart';

import '../models/chapter.dart';
import '../models/manga.dart';
import '../services/download/download_manager.dart';
import '../services/manga_api.dart';
import '../theme/tokens.dart';
import '../widgets/glass_card.dart';
import '../widgets/manga_cover.dart';
import '../widgets/status_views.dart';
import 'reader_page.dart';

class DownloadsPage extends StatefulWidget {
  final MangaApi api;
  const DownloadsPage({super.key, required this.api});

  @override
  State<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends State<DownloadsPage> {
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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: DownloadManager.instance,
        builder: (context, _) {
          final dm = DownloadManager.instance;
          final tasks = dm.tasks;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.loose,
                  AppSpace.page,
                  0,
                ),
                child: Text(
                  'Tải xuống',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              Expanded(
                child: tasks.isEmpty
                    ? const EmptyView(
                        icon: Icons.download_outlined,
                        message: 'Chưa có chương nào đang tải.',
                        hint: 'Vào chi tiết truyện và bấm nút tải.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpace.page),
                        itemCount: tasks.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpace.tight),
                        itemBuilder: (context, i) => _TaskTile(
                          task: tasks[i],
                          onRead: () => _open(tasks[i]),
                          onRemove: () => _remove(tasks[i]),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  final DownloadTask task;
  final VoidCallback onRead;
  final VoidCallback onRemove;
  const _TaskTile({
    required this.task,
    required this.onRead,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = task.total == 0 ? null : task.progress / task.total;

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
          const SizedBox(width: AppSpace.tight),
          if (task.status == DownloadStatus.done)
            IconButton(
              tooltip: 'Đọc offline',
              icon: const Icon(Icons.play_circle_outline),
              onPressed: onRead,
            ),
          IconButton(
            tooltip: 'Xoá',
            icon: const Icon(Icons.delete_outline),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  final DownloadTask task;

  /// null = chưa biết tổng số trang -> thanh chạy vô định thay vì đứng im ở 0.
  final double? progress;
  const _StatusBar({required this.task, required this.progress});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    String label;
    Color color;
    switch (task.status) {
      case DownloadStatus.queued:
        label = 'Đang chờ';
        color = p.textFaint;
      case DownloadStatus.downloading:
        label = '${task.progress}/${task.total} trang';
        color = p.accentOnSurface;
      case DownloadStatus.error:
        label = 'Lỗi: ${task.error ?? 'unknown'}';
        color = p.warn;
      case DownloadStatus.done:
        label = 'Đã tải ${task.total} trang';
        color = p.online;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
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
          ),
        ),
      ],
    );
  }
}

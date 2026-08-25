import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../services/download/download_manager.dart';
import '../services/manga_api.dart';
import '../theme/tokens.dart';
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
  Future<void> _open(DownloadTask task) async {
    try {
      final chapters = await widget.api.fetchChapters(task.mangaId);
      final manga = Manga(
        id: task.mangaId,
        title: task.mangaTitle,
        coverUrl: task.coverUrl,
      );
      if (!mounted) return;
      final idx = chapters.indexWhere((c) => c.id == task.chapterId);
      if (idx < 0) return;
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
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Không mở được chương: $e')));
    }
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
                          onRemove: () =>
                              dm.remove(tasks[i].mangaId, tasks[i].chapterId),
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
    final p = context.palette;
    final theme = Theme.of(context);
    final progress = task.total == 0 ? 0.0 : task.progress / task.total;

    return Container(
      padding: const EdgeInsets.all(AppSpace.normal),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(AppControl.radius),
        border: Border.all(color: p.divider),
      ),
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
  final double progress;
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

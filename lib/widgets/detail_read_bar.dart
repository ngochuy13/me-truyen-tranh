import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../services/storage/history_store.dart';
import '../theme/tokens.dart';

/// Thanh đọc ghim dưới đáy màn Chi tiết: "Đọc tiếp" (nếu có tiến độ) kèm
/// "Từ đầu", hoặc chỉ một nút "Đọc từ đầu" khi chưa đọc bao giờ.
///
/// Tách riêng khỏi `DetailPage` để giữ màn gọn. `onContinue` / `onReadFromStart`
/// do cha truyền vào — widget này chỉ đọc lịch sử và quyết định hiển thị gì.
class DetailReadBar extends StatelessWidget {
  final Manga manga;

  /// Số chương hiện có — nút đọc mở bằng `chapters.first` nên vô hiệu khi
  /// chưa có chương nào.
  final int chapterCount;

  /// Còn tải chương thì chưa có con số "Chương N" chuẩn — hiện skeleton giữ
  /// chiều cao, tránh bar nhảy khi dữ liệu về.
  final bool loading;

  /// Đẩy màn đọc tới đúng chương + trang trong [entry] (chỉ mở khi có tiến độ).
  final Future<void> Function(HistoryEntry entry)? onContinue;

  /// Đọc từ đầu — mở `chapters.first`. Trả `null` khi chưa mở được.
  final VoidCallback? onReadFromStart;

  const DetailReadBar({
    super.key,
    required this.manga,
    required this.chapterCount,
    required this.loading,
    this.onContinue,
    this.onReadFromStart,
  });

  // Tìm mục lịch sử của đúng truyện này (một mục / truyện).
  HistoryEntry? _historyEntry() {
    for (final e in HistoryStore.instance.entries) {
      if (e.mangaId == manga.id) return e;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    // Còn tải chương thì chưa có con số "Chương N" chuẩn — giữ chiều cao bar
    // bằng skeleton để không nhảy khi dữ liệu về.
    if (loading) {
      return _BarBox(
        child: const SizedBox(
          height: AppControl.primaryButtonHeight,
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
      );
    }

    final entry = _historyEntry();
    final canFromStart = chapterCount > 0 && onReadFromStart != null;
    if (entry == null) {
      return _BarBox(
        child: FilledButton.icon(
          onPressed: canFromStart ? onReadFromStart : null,
          icon: const Icon(Icons.play_arrow_rounded, size: 18),
          label: const Text('Đọc từ đầu'),
        ),
      );
    }

    final continueFn = onContinue;
    return _BarBox(
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              onPressed: continueFn == null ? null : () => continueFn(entry),
              icon: const Icon(Icons.play_arrow_rounded, size: 18),
              label: Text('Đọc tiếp ${entry.chapterTitle}'),
            ),
          ),
          const SizedBox(width: AppSpace.normal),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: canFromStart ? onReadFromStart : null,
              icon: const Icon(Icons.menu_book_outlined, size: 18),
              label: const Text('Từ đầu'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Khung bar ghim dưới đáy — viền trên + nền theo bảng màu để tách khỏi nội
/// dung đang cuộn phía trên.
class _BarBox extends StatelessWidget {
  final Widget child;
  const _BarBox({required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.palette.windowBg,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.page,
            AppSpace.tight,
            AppSpace.page,
            AppSpace.tight,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Divider(height: 1, thickness: 1),
              const SizedBox(height: AppSpace.normal),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

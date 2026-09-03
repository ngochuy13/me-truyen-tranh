import 'package:flutter/material.dart';

import '../services/storage/view_mode.dart';

/// Nút đổi lưới ⇄ danh sách, dùng chung ở Truyện mới / Tìm kiếm / Tủ truyện.
///
/// Icon vẽ **bố cục sẽ nhận được sau khi bấm**, không phải bố cục đang xem —
/// đây là nút hành động, không phải huy hiệu trạng thái; tooltip nói rõ điều đó
/// để không ai phải bấm thử mới biết.
class ViewModeButton extends StatelessWidget {
  const ViewModeButton({super.key});

  @override
  Widget build(BuildContext context) {
    final store = ViewModeStore.instance;
    return ValueListenableBuilder<MangaViewMode>(
      valueListenable: store.mode,
      builder: (context, mode, _) {
        final toGrid = mode == MangaViewMode.list;
        return IconButton(
          key: const ValueKey('view-mode-button'),
          tooltip: toGrid ? 'Xem dạng lưới bìa' : 'Xem dạng danh sách',
          onPressed: store.toggle,
          icon: Icon(
            toGrid ? Icons.grid_view_rounded : Icons.view_list_rounded,
          ),
        );
      },
    );
  }
}

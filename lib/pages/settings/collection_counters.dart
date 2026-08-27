import 'package:flutter/material.dart';

import '../../services/download/download_manager.dart';
import '../../services/storage/library_store.dart';
import 'setting_tile.dart';

/// Số truyện đang theo dõi + số chương đã tải.
///
/// Hai số này đổi khi người dùng thao tác ở màn khác, nên phải nghe store —
/// đọc thẳng `instance` một lần là màn Cài đặt đứng số cũ mãi.
class CollectionCounters extends StatelessWidget {
  const CollectionCounters({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        LibraryStore.instance,
        DownloadManager.instance,
      ]),
      builder: (context, _) => Column(
        children: [
          SettingTile(
            icon: Icons.favorite_outline,
            title: 'Tủ truyện',
            subtitle:
                '${LibraryStore.instance.items.length} truyện đang theo dõi',
          ),
          const Divider(height: 1),
          SettingTile(
            icon: Icons.download_outlined,
            title: 'Đã tải',
            subtitle: '${DownloadManager.instance.installedCount} chương',
          ),
        ],
      ),
    );
  }
}

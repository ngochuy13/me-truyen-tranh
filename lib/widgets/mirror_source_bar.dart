import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../services/source/manga_source.dart';
import '../theme/tokens.dart';


/// Dải chọn nguồn khi cùng một bộ truyện có mặt ở nhiều nguồn.
///
/// Các site clone chép chung một kho, nên trang chủ gộp chúng thành một thẻ.
/// Người dùng vẫn cần đổi được nguồn ngay tại đây: nguồn đang xem có thể thiếu
/// chương mới, chết giữa chừng, hoặc bản dịch xấu — mà truyện thì vẫn nằm
/// nguyên ở nguồn bên cạnh.
///
/// Tự ẩn khi truyện chỉ có một nguồn.
class MirrorSourceBar extends StatelessWidget {
  /// Bản đang xem — [Manga.mirrors] là các bản ở nguồn khác.
  final Manga manga;

  /// Chọn một bản khác để đọc. Trả về đúng [Manga] của nguồn được chọn.
  final ValueChanged<Manga> onPick;

  const MirrorSourceBar({
    super.key,
    required this.manga,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    if (manga.mirrors.isEmpty) return const SizedBox.shrink();
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.tight),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.layers_outlined, size: 13, color: palette.textFaint),
              const SizedBox(width: 5),
              Text(
                'Truyện này có ở ${manga.sourceCount} nguồn',
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: palette.textFaint),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: AppSpace.tight,
            runSpacing: AppSpace.tight,
            children: [
              ChoiceChip(
                label: Text(_labelOf(manga.sourceId)),
                selected: true,
                onSelected: (_) {}, // đang ở nguồn này rồi
              ),
              for (final mirror in manga.mirrors)
                ChoiceChip(
                  label: Text(_labelOf(mirror.sourceId)),
                  selected: false,
                  onSelected: (_) => onPick(mirror),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Nhãn nguồn. Id rỗng = bản của nguồn đang đăng nhập (đường một-nguồn cũ),
  /// `SourceRegistry.byId` tự lùi về nguồn mặc định.
  static String _labelOf(String sourceId) =>
      SourceRegistry.byId(sourceId).label;
}

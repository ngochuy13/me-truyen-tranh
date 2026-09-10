import 'package:flutter/material.dart';

import '../../services/manga_api.dart';
import '../../theme/tokens.dart';
import '../../widgets/view_mode_button.dart';

/// Thanh tiêu đề trang chủ — sliver **nổi** (`floating`).
///
/// Nằm chung mạch cuộn với ô tìm kiếm + bộ lọc nên cuộn xuống là cả cụm trôi
/// đi, lưới bìa chiếm trọn màn. Riêng thanh này vuốt ngược lên một chút là hiện
/// lại: nút làm mới / đổi bố cục vẫn trong tầm tay mà không phải cuộn về tận
/// đầu trang (cùng nhịp app bar trang chủ me-truyen-chu).
class HomeAppBar extends StatelessWidget {
  final MangaApi api;

  /// Lề ngang của trang — tiêu đề và cụm nút thẳng hàng với ô tìm kiếm.
  final double gutter;
  final VoidCallback onRefresh;

  /// Bấm badge nguồn lỗi.
  final VoidCallback onRetry;

  const HomeAppBar({
    super.key,
    required this.api,
    required this.gutter,
    required this.onRefresh,
    required this.onRetry,
  });

  /// Hàng nút cao 48 cộng đệm `tight` trên dưới.
  static const double _height = kMinInteractiveDimension + AppSpace.tight * 2;

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      floating: true,
      // Trang gốc của một tab: không có gì để quay lại.
      automaticallyImplyLeading: false,
      toolbarHeight: _height,
      titleSpacing: gutter,
      actionsPadding: EdgeInsetsDirectional.only(end: gutter),
      title: Text(
        'Truyện mới',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      actions: [
        _SourceHealthBadge(api: api, onRetry: onRetry),
        const ViewModeButton(),
        IconButton(
          tooltip: 'Làm mới',
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }
}

/// Badge trạng thái nguồn trên Home (mirror `home_feed_view.dart` của chu):
/// chỉ hiện khi nguồn đang chọn có vẻ lỗi (các request gần đây không với tới
/// host). Bấm để thử lại feed. Khoẻ mạnh thì không chiếm chỗ.
class _SourceHealthBadge extends StatelessWidget {
  final MangaApi api;
  final VoidCallback onRetry;
  const _SourceHealthBadge({required this.api, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: api.sourceHealthy,
      builder: (context, healthy, _) {
        if (healthy) return const SizedBox.shrink();
        return IconButton(
          key: const ValueKey('source-health-badge'),
          tooltip:
              'Nguồn "${api.source.label}" có vẻ đang lỗi — bấm để thử lại',
          onPressed: onRetry,
          icon: Icon(Icons.cloud_off_outlined, color: context.palette.warn),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../utils/responsive.dart';

/// Bộ khung tải (skeleton) thay cho vòng quay đặc giữa màn hình.
///
/// Vòng quay chỉ nói "đang bận"; skeleton nói *sắp có gì ở đâu*, nên mắt kịp
/// đặt vào chỗ tiêu đề/bìa trước khi dữ liệu về và trang không nhảy layout khi
/// đổi. Vẽ khối phẳng theo [AppPalette.cardBg], nhấp nháy bằng opacity — không
/// cần thêm dependency shimmer.

/// Một khối xương: chữ nhật bo góc, màu nền card, opacity nhấp nháy.
class SkeletonBox extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const SkeletonBox({
    super.key,
    this.width = double.infinity,
    this.height = 14,
    this.borderRadius,
  });

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    lowerBound: 0.35,
    upperBound: 0.75,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = context.palette.cardBg;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) => Opacity(opacity: _ctrl.value, child: child),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: base,
          borderRadius:
              widget.borderRadius ?? BorderRadius.circular(AppControl.radius),
        ),
      ),
    );
  }
}

/// Nền bìa — cùng tông với placeholder của `MangaCover`, để lúc ảnh thật về
/// không đổi màu nền dưới chân ảnh.
class CoverSkeletonBody extends StatelessWidget {
  const CoverSkeletonBody({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.surfaceContainerHighest, scheme.surfaceContainerHigh],
        ),
      ),
      child: Icon(Icons.image_outlined, color: scheme.outline, size: 24),
    );
  }
}

/// Khối xương bìa cỡ cố định.
class CoverSkeleton extends StatelessWidget {
  final double? width;
  final double? height;
  final double radius;

  const CoverSkeleton({
    super.key,
    this.width,
    this.height,
    this.radius = AppControl.radius,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: const CoverSkeletonBody(),
      ),
    );
  }
}

/// Khung một dòng danh sách truyện (khớp dáng `MangaTile`).
class MangaTileSkeleton extends StatelessWidget {
  const MangaTileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.normal),
      decoration: BoxDecoration(
        color: context.palette.cardBg.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppControl.cardRadius),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CoverSkeleton(width: 62, height: 86),
          SizedBox(width: AppSpace.normal + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 200, height: 16),
                SizedBox(height: AppSpace.tight),
                SkeletonBox(width: 120, height: 12),
                SizedBox(height: AppSpace.normal + 2),
                SkeletonBox(width: 90, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Khung một ô lưới bìa (khớp `MangaCard`: bìa co theo ô + tên + dòng phụ).
class MangaCardSkeleton extends StatelessWidget {
  const MangaCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.all(
              Radius.circular(AppControl.cardRadius),
            ),
            child: CoverSkeletonBody(),
          ),
        ),
        SizedBox(height: AppSpace.tight),
        SkeletonBox(height: 14),
        SizedBox(height: 6),
        SkeletonBox(width: 80, height: 11),
      ],
    );
  }
}

/// Lưới bìa đang tải. [columns] lấy từ `Breakpoints.storyColumns` để skeleton
/// và lưới thật cùng số cột — đổi qua lại không nhảy.
class GridSkeleton extends StatelessWidget {
  final int columns;
  final int rows;
  final EdgeInsets padding;
  final double aspectRatio;

  const GridSkeleton({
    super.key,
    required this.columns,
    this.rows = 3,
    this.padding = const EdgeInsets.all(AppSpace.loose),
    this.aspectRatio = 0.56,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      // Bọc trong ListView của HomeSkeleton -> phải shrinkWrap, không thì
      // viewport dọc lồng nhau nhận chiều cao vô hạn và ném assert.
      shrinkWrap: true,
      // Skeleton không được cuộn: nó chỉ giữ chỗ, cuộn được sẽ làm người dùng
      // tưởng phía dưới đã có nội dung.
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        childAspectRatio: aspectRatio,
        mainAxisSpacing: AppSpace.loose,
        crossAxisSpacing: AppSpace.loose,
      ),
      itemCount: columns * rows,
      itemBuilder: (_, _) => const MangaCardSkeleton(),
    );
  }
}

/// Danh sách dòng đang tải (kết quả tìm, thư viện dạng dòng).
class ListSkeleton extends StatelessWidget {
  final int count;
  final EdgeInsets padding;

  const ListSkeleton({
    super.key,
    this.count = 6,
    this.padding = const EdgeInsets.all(AppSpace.loose),
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.normal),
      itemBuilder: (_, _) => const MangaTileSkeleton(),
    );
  }
}

/// Khung trang chủ: hero + thanh lọc + lưới (hoặc danh sách trên máy hẹp).
class HomeSkeleton extends StatelessWidget {
  final int columns;
  const HomeSkeleton({super.key, this.columns = 1});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.loose),
      children: [
        const SkeletonBox(
          height: 190,
          borderRadius: BorderRadius.all(Radius.circular(AppCard.radius)),
        ),
        const SizedBox(height: AppSpace.section),
        Row(
          children: [
            for (final w in const [72.0, 96.0, 64.0, 88.0]) ...[
              SkeletonBox(
                width: w,
                height: AppControl.pillHeight,
                borderRadius: BorderRadius.circular(AppControl.pillRadius),
              ),
              const SizedBox(width: AppSpace.tight),
            ],
          ],
        ),
        const SizedBox(height: AppSpace.section),
        if (columns > 1)
          GridSkeleton(
            columns: columns,
            rows: 2,
            padding: EdgeInsets.zero,
            // Cùng tỉ lệ ô với lưới thật, nếu không thì lúc dữ liệu về, các
            // hàng nhảy vị trí đúng một nhịp — trông như trang bị giật.
            aspectRatio: Breakpoints.coverAspectRatio(columns),
          )
        else
          const ListSkeleton(count: 4, padding: EdgeInsets.zero),
      ],
    );
  }
}

/// Khung trang chi tiết: bìa + tên + nút đọc + vài dòng chương.
class DetailSkeleton extends StatelessWidget {
  const DetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.section),
      children: const [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CoverSkeleton(
              width: AppControl.coverWidth,
              height: AppControl.coverHeight,
            ),
            SizedBox(width: AppSpace.loose),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(height: 22),
                  SizedBox(height: AppSpace.normal),
                  SkeletonBox(width: 150, height: 14),
                  SizedBox(height: AppSpace.tight),
                  SkeletonBox(width: 110, height: 14),
                  SizedBox(height: AppSpace.section),
                  SkeletonBox(
                    width: 140,
                    height: AppControl.primaryButtonHeight,
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppControl.radius),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: AppSpace.section),
        SkeletonBox(height: 12),
        SizedBox(height: AppSpace.tight),
        SkeletonBox(height: 12),
        SizedBox(height: AppSpace.tight),
        SkeletonBox(width: 220, height: 12),
        SizedBox(height: AppSpace.section),
        SkeletonBox(width: 110, height: 16),
        SizedBox(height: AppSpace.normal),
        _ChapterRowSkeleton(),
        _ChapterRowSkeleton(),
        _ChapterRowSkeleton(),
        _ChapterRowSkeleton(),
        _ChapterRowSkeleton(),
      ],
    );
  }
}

class _ChapterRowSkeleton extends StatelessWidget {
  const _ChapterRowSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: AppSpace.normal),
      child: SkeletonBox(
        height: 48,
        borderRadius: BorderRadius.all(Radius.circular(AppControl.radius)),
      ),
    );
  }
}

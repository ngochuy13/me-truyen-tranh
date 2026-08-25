import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Card kính: nền đục + hairline rim + shadow mềm — bề mặt nội dung chuẩn của
/// app (mirror `GlassCard` của me-truyen-chu).
///
/// Có [onTap] thì card sáng lên + shadow dày hơn khi hover (chỉ desktop có
/// hover; trên mobile là no-op). Tự clip nội dung theo bo góc nên ảnh/bìa bên
/// trong không lòi góc vuông ra ngoài.
class GlassCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  /// Bề mặt lõm bên trong một card khác (nền nhạt hơn, không shadow).
  final bool isInset;

  const GlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpace.loose),
    this.isInset = false,
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final card = context.card;
    final radius = BorderRadius.circular(AppControl.cardRadius);
    final lifted = _hovered && widget.onTap != null;

    final surface = AnimatedContainer(
      duration: AppMotion.hover,
      curve: AppMotion.curve,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: widget.isInset
            ? card.inset
            : (lifted ? p.cardBgHover : p.cardBg),
        borderRadius: radius,
        border: Border.all(color: context.glass.hair),
        boxShadow: widget.isInset
            ? null
            : (lifted ? card.heroShadow : card.shadow),
      ),
      child: Padding(padding: widget.padding, child: widget.child),
    );

    final onTap = widget.onTap;
    if (onTap == null) return surface;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Stack(
        children: [
          surface,
          // Ripple nằm TRÊN card: đặt InkWell làm cha sẽ bị AnimatedContainer
          // (có màu nền) che mất splash. Positioned.fill giữ vùng chạm phủ
          // đúng bằng card.
          Positioned.fill(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                hoverColor: Colors.transparent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Card kính: nền đục + hairline rim + shadow mềm (guide §8.3).
class GlassCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool isInset;

  const GlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpace.loose),
    this.isInset = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final border = Border.all(color: p.divider);
    final decoration = BoxDecoration(
      color: isInset
          ? p.panelBg
          : p.cardBg,
      borderRadius: BorderRadius.circular(AppControl.radius),
      border: border,
      boxShadow: isInset ? null : null,
    );

    final content = Padding(padding: padding, child: child);
    if (onTap == null) {
      return DecoratedBox(
        decoration: decoration,
        child: isInset ? content : content,
      );
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppControl.radius),
        hoverColor: context.surface.hoverFill,
        child: DecoratedBox(
          decoration: decoration,
          child: content,
        ),
      ),
    );
  }
}

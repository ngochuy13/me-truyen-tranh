import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Logo thương hiệu: khối bo góc gradient + glyph sách — **cùng hình với icon
/// launcher** (`tool/make_app_icon.py` vẽ từ đúng [AppBrand.colors] và
/// [AppBrand.mark]), nên logo trong app và icon trên Dock là một.
///
/// [showText] để kèm tên app (dùng khi thanh điều hướng đang mở rộng).
class AppLogo extends StatelessWidget {
  final double size;
  final bool showText;

  const AppLogo({super.key, this.size = 40, this.showText = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(size * 0.3);
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppBrand.gradient,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppBrand.colors.first.withValues(alpha: 0.45),
            blurRadius: size * 0.4,
            offset: Offset(0, size * 0.14),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Ánh sáng chéo góc trên — cùng vệt sheen của icon launcher.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.center,
                  colors: [
                    Colors.white.withValues(alpha: 0.35),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Icon(AppBrand.mark, color: Colors.white, size: size * 0.52),
        ],
      ),
    );

    if (!showText) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.32),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Mê Truyện',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: size * 0.46,
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                  color: scheme.onSurface,
                ),
              ),
              Text(
                'TRANH',
                maxLines: 1,
                style: TextStyle(
                  fontSize: size * 0.26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

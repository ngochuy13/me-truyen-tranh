import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Bìa truyện với placeholder + loading + error.
class MangaCover extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final double radius;

  const MangaCover({
    super.key,
    this.url,
    this.width,
    this.height,
    this.radius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final w = width ?? AppControl.coverWidth;
    final h = height ?? AppControl.coverHeight;
    final placeholder = Container(
      width: w,
      height: h,
      color: p.cardBg,
      alignment: Alignment.center,
      child: Icon(Icons.image_outlined, color: p.textFaint, size: 28),
    );
    if (url == null || url!.isEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: placeholder,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CachedNetworkImage(
        imageUrl: url!,
        width: w,
        height: h,
        fit: BoxFit.cover,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      ),
    );
  }
}

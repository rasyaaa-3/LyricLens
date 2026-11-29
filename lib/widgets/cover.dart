import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme.dart';

/// Cover album persegi. Kalau [size] null, ukurannya mengikuti lebar yang tersedia.
class Cover extends StatelessWidget {
  final String url;
  final double? size;
  final double radius;
  const Cover({super.key, required this.url, this.size, this.radius = 10});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final s = size ?? c.maxWidth;
      final placeholder = Container(
        width: s,
        height: s,
        color: AppColors.surfaceHigh,
        alignment: Alignment.center,
        child: Icon(Icons.music_note, color: AppColors.muted, size: s * 0.4),
      );
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: url.isEmpty
            ? placeholder
            : CachedNetworkImage(
                imageUrl: url,
                width: s,
                height: s,
                fit: BoxFit.cover,
                placeholder: (_, __) => placeholder,
                errorWidget: (_, __, ___) => placeholder,
              ),
      );
    });
  }
}

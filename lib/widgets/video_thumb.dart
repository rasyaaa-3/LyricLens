import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme.dart';

/// Thumbnail video YouTube 16:9. Mencoba resolusi tertinggi dulu (maxres),
/// kalau video itu tidak punya, turun ke ukuran medium.
class VideoThumb extends StatefulWidget {
  final String videoId;
  const VideoThumb({super.key, required this.videoId});

  @override
  State<VideoThumb> createState() => _VideoThumbState();
}

class _VideoThumbState extends State<VideoThumb> {
  int _i = 0;

  List<String> get _urls => [
        'https://i.ytimg.com/vi/${widget.videoId}/maxresdefault.jpg',
        'https://i.ytimg.com/vi/${widget.videoId}/mqdefault.jpg',
      ];

  @override
  Widget build(BuildContext context) {
    final box = Container(color: AppColors.surfaceHigh);
    return CachedNetworkImage(
      key: ValueKey('${widget.videoId}_$_i'),
      imageUrl: _urls[_i],
      fit: BoxFit.cover,
      placeholder: (_, __) => box,
      errorWidget: (_, __, ___) {
        if (_i < _urls.length - 1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _i++);
          });
        }
        return box;
      },
    );
  }
}

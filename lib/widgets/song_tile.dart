import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../providers/favorites_provider.dart';
import '../screens/detail_screen.dart';
import '../theme.dart';
import 'cover.dart';

/// Baris lagu. Kalau [rank] diisi, nomor urut chart tampil di kiri.
class SongTile extends StatelessWidget {
  final Song song;
  final int? rank;
  const SongTile({super.key, required this.song, this.rank});

  @override
  Widget build(BuildContext context) {
    final fav = context.select<FavoritesProvider, Song?>((p) => p.find(song.trackId));
    return InkWell(
      onTap: () => openSong(context, song),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            if (rank != null)
              SizedBox(
                width: 30,
                child: Text('$rank', style: display(15, color: AppColors.muted)),
              ),
            Cover(url: song.artworkUrl, size: 52),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(song.title,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: display(15)),
                  const SizedBox(height: 2),
                  Text(
                    song.year == '-' ? song.artist : '${song.artist}, ${song.year}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            if (fav != null) ...[
              if (fav.lyrics != null)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(Icons.download_done, size: 18, color: AppColors.muted),
                ),
              const Icon(Icons.favorite, size: 18, color: AppColors.accent),
            ] else
              const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

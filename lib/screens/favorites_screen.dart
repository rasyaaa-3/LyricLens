import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../providers/favorites_provider.dart';
import '../theme.dart';
import '../widgets/cover.dart';
import '../widgets/state_views.dart';
import 'detail_screen.dart';

/// Halaman 5: lagu favorit dari penyimpanan lokal. Hapus lewat tombol silang di cover (ada undo).
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final fav = context.watch<FavoritesProvider>();
    final items = fav.items;
    final offline = items.where((e) => e.lyrics != null).length;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Text('Favorit', style: display(30, weight: FontWeight.w700)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Text('${items.length} lagu · $offline lirik tersimpan offline',
                style: const TextStyle(color: AppColors.muted)),
          ),
          Expanded(
            child: !fav.loaded
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                    ? const EmptyView(
                        icon: Icons.favorite_border,
                        title: 'Belum ada favorit',
                        subtitle: 'Buka detail lagu lalu tekan ikon hati untuk menyimpannya.',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        // Lebar kartu dibatasi, jadi di PC jumlah kolomnya bertambah
                        // dan cover tidak membesar berlebihan.
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 170,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 18,
                          childAspectRatio: 0.76,
                        ),
                        itemCount: items.length,
                        itemBuilder: (context, i) => _FavCard(song: items[i]),
                      ),
          ),
        ],
      ),
    );
  }
}

class _FavCard extends StatelessWidget {
  final Song song;
  const _FavCard({required this.song});

  void _remove(BuildContext context) {
    final provider = context.read<FavoritesProvider>();
    provider.remove(song);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('"${song.title}" dihapus'),
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: AppColors.accent,
          onPressed: () => provider.save(song),
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openSong(context, song),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: Cover(url: song.artworkLarge, radius: 14)),
                  if (song.lyrics != null)
                    const Positioned(
                      left: 7,
                      top: 7,
                      child: _Badge(icon: Icons.download_done, color: AppColors.accent),
                    ),
                  Positioned(
                    right: 7,
                    top: 7,
                    child: GestureDetector(
                      onTap: () => _remove(context),
                      child: const Tooltip(
                        message: 'Hapus dari favorit',
                        child: _Badge(icon: Icons.close, color: AppColors.text),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: display(13.5)),
            Text(song.artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _Badge({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: const BoxDecoration(color: Color(0xB30E0E12), shape: BoxShape.circle),
      child: Icon(icon, size: 14, color: color),
    );
  }
}

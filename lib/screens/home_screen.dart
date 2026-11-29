import 'package:flutter/material.dart';

import '../models/song.dart';
import '../services/chart_service.dart';
import '../theme.dart';
import '../widgets/cover.dart';
import '../widgets/song_tile.dart';
import '../widgets/state_views.dart';
import 'detail_screen.dart';

/// Halaman 1: Beranda. Pilih "Semua" untuk ringkasan tiap negara,
/// atau pilih satu negara untuk melihat lagu populernya secara lengkap.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _sel = 'all';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Text('Lagi populer', style: display(30, weight: FontWeight.w700)),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text('Paling banyak diputar di Apple Music.',
                style: TextStyle(color: AppColors.muted)),
          ),
          const SizedBox(height: 14),
          // Pil negara dibuat sendiri (bukan ChoiceChip) supaya teksnya tidak terpotong.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _Pill(
                  label: 'Semua',
                  selected: _sel == 'all',
                  onTap: () => setState(() => _sel = 'all'),
                ),
                for (final c in chartCountries)
                  _Pill(
                    label: c.name,
                    selected: _sel == c.code,
                    onTap: () => setState(() => _sel = c.code),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: _sel == 'all'
                ? _AllView(onSelect: (code) => setState(() => _sel = code))
                : _CountryView(
                    key: ValueKey(_sel),
                    country: chartCountries.firstWhere((c) => c.code == _sel),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Pill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? AppColors.accent : AppColors.surface,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Text(
              label,
              softWrap: false,
              style: TextStyle(
                color: selected ? AppColors.bg : AppColors.text,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Semua negara
class _AllView extends StatelessWidget {
  final ValueChanged<String> onSelect;
  const _AllView({required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: chartCountries.length,
      itemBuilder: (_, i) {
        final c = chartCountries[i];
        return _CountrySection(key: ValueKey(c.code), country: c, onSeeAll: () => onSelect(c.code));
      },
    );
  }
}

/// Satu baris negara di tampilan "Semua". Dimuat sendiri-sendiri (lazy),
/// jadi kalau satu negara gagal, negara lain tetap tampil.
class _CountrySection extends StatefulWidget {
  final ChartCountry country;
  final VoidCallback onSeeAll;
  const _CountrySection({super.key, required this.country, required this.onSeeAll});

  @override
  State<_CountrySection> createState() => _CountrySectionState();
}

class _CountrySectionState extends State<_CountrySection> {
  late Future<List<Song>> _future = ChartService.instance.mostPlayed(widget.country.code);

  void _retry() {
    setState(() {
      _future = ChartService.instance.mostPlayed(widget.country.code, force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 8, 8),
          child: Row(
            children: [
              Text(widget.country.name, style: display(20)),
              const Spacer(),
              TextButton(
                onPressed: widget.onSeeAll,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [Text('Lihat semua'), Icon(Icons.chevron_right, size: 18)],
                ),
              ),
            ],
          ),
        ),
        FutureBuilder<List<Song>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const SizedBox(
                height: 236,
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              );
            }
            if (snap.hasError) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 18, color: AppColors.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Chart ${widget.country.name} gagal dimuat. ${snap.error}',
                          style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    ),
                    TextButton(onPressed: _retry, child: const Text('Coba lagi')),
                  ],
                ),
              );
            }
            final songs = snap.data ?? [];
            if (songs.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Text('Chart belum tersedia untuk negara ini.',
                    style: TextStyle(color: AppColors.muted)),
              );
            }
            return _RankCarousel(songs: songs.take(10).toList());
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Satu negara
class _CountryView extends StatefulWidget {
  final ChartCountry country;
  const _CountryView({super.key, required this.country});

  @override
  State<_CountryView> createState() => _CountryViewState();
}

class _CountryViewState extends State<_CountryView> {
  late Future<List<Song>> _future = ChartService.instance.mostPlayed(widget.country.code);

  void _load({bool force = false}) {
    setState(() {
      _future = ChartService.instance.mostPlayed(widget.country.code, force: force);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Song>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return ErrorView(
            message: 'Chart ${widget.country.name} gagal dimuat.\n${snap.error}',
            onRetry: () => _load(force: true),
          );
        }
        final songs = snap.data ?? [];
        if (songs.isEmpty) {
          return EmptyView(
            icon: Icons.queue_music,
            title: 'Chart belum tersedia',
            subtitle: 'Apple belum menyediakan chart untuk ${widget.country.name}.',
          );
        }
        final top = songs.take(10).toList();
        final rest = songs.skip(10).toList();
        return RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: AppColors.surface,
          onRefresh: () async {
            _load(force: true);
            try {
              await _future;
            } catch (_) {}
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 10, bottom: 24),
            children: [
              _RankCarousel(songs: top),
              if (rest.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 6),
                  child: Text('Tangga lagu', style: display(20)),
                ),
                // Di layar lebar, daftar dibagi 2 kolom supaya ruang kosong terpakai.
                LayoutBuilder(builder: (context, c) {
                  final cols = c.maxWidth >= 900 ? 2 : 1;
                  final w = c.maxWidth / cols;
                  return Wrap(
                    children: [
                      for (var i = 0; i < rest.length; i++)
                        SizedBox(width: w, child: SongTile(song: rest[i], rank: i + 11)),
                    ],
                  );
                }),
              ],
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------- Carousel
class _RankCarousel extends StatefulWidget {
  final List<Song> songs;
  const _RankCarousel({required this.songs});

  @override
  State<_RankCarousel> createState() => _RankCarouselState();
}

class _RankCarouselState extends State<_RankCarousel> {
  final _sc = ScrollController();

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  void _move(double dir) {
    if (!_sc.hasClients) return;
    final target = (_sc.offset + dir * 520).clamp(0.0, _sc.position.maxScrollExtent);
    _sc.animateTo(target, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 236,
      child: LayoutBuilder(builder: (context, c) {
        final wide = c.maxWidth > 700;
        return Stack(
          children: [
            ListView.separated(
              controller: _sc,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: widget.songs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (_, i) => _TopCard(rank: i + 1, song: widget.songs[i]),
            ),
            // Tombol panah untuk pengguna mouse di PC.
            if (wide) ...[
              Positioned(left: 6, top: 62, child: _ArrowButton(Icons.chevron_left, () => _move(-1))),
              Positioned(right: 6, top: 62, child: _ArrowButton(Icons.chevron_right, () => _move(1))),
            ],
          ],
        );
      }),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _ArrowButton(this.icon, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xCC0E0E12),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 24)),
      ),
    );
  }
}

class _TopCard extends StatelessWidget {
  final int rank;
  final Song song;
  const _TopCard({required this.rank, required this.song});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openSong(context, song),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: SizedBox(
          width: 160,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  Cover(url: song.artworkLarge, size: 160, radius: 18),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('#$rank',
                          style: display(12, weight: FontWeight.w700, color: AppColors.bg)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: display(14)),
              const SizedBox(height: 2),
              Text(song.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ],
          ),
        ),
      ),
    );
  }
}

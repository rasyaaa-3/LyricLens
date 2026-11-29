import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../models/song.dart';
import '../models/video_info.dart';
import '../providers/favorites_provider.dart';
import '../services/api_exception.dart';
import '../services/itunes_service.dart';
import '../services/lrclib_service.dart';
import '../services/romanizer_service.dart';
import '../services/video_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../utils/script_detector.dart';
import '../widgets/app_background.dart';
import '../widgets/cover.dart';
import '../widgets/lyrics_view.dart';
import '../widgets/state_views.dart';
import '../widgets/video_thumb.dart';
import 'reader_screen.dart';

void openSong(BuildContext context, Song song) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(song: song)));
}

/// Halaman 3: info lagu + video resmi di atas, geser ke bawah untuk lirik (+ romanisasi).
class DetailScreen extends StatefulWidget {
  final Song song;
  const DetailScreen({super.key, required this.song});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late Song _song = widget.song;
  Color _tint = const Color(0xFF2E2A45);

  VideoInfo? _video;
  bool _videoLoading = true;

  String? _lyrics;
  bool _loading = true;
  bool _notFound = false;
  String? _error;

  List<String?>? _roman;
  bool _romanLoading = false;
  bool _romanFailed = false;
  bool _showRoman = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _loadTint();
    await _enrich();
    _loadVideo(); // berjalan paralel dengan lirik
    await _loadLyrics();
  }

  /// Warna header diambil dari cover album (fungsi bawaan Flutter, tanpa package tambahan).
  Future<void> _loadTint() async {
    if (_song.artworkUrl.isEmpty) return;
    try {
      final scheme = await ColorScheme.fromImageProvider(
        provider: CachedNetworkImageProvider(_song.artworkLarge),
        brightness: Brightness.dark,
      );
      if (mounted) setState(() => _tint = scheme.primaryContainer);
    } catch (_) {}
  }

  /// Lagu dari chart belum punya album & durasi, jadi dilengkapi lewat iTunes lookup.
  Future<void> _enrich() async {
    if (_song.album.isNotEmpty && _song.durationMs > 0) return;
    try {
      final full = await ItunesService.instance.lookup(_song.trackId);
      if (full != null && mounted) setState(() => _song = full);
    } catch (_) {}
  }

  Future<void> _loadVideo() async {
    setState(() => _videoLoading = true);
    try {
      final v = await VideoService.instance.find(_song);
      if (!mounted) return;
      setState(() {
        _video = v;
        _videoLoading = false;
      });
    } on ApiException {
      if (!mounted) return;
      setState(() => _videoLoading = false); // diam-diam pakai cover album
    }
  }

  Future<void> _loadLyrics() async {
    final favorites = context.read<FavoritesProvider>();
    setState(() {
      _loading = true;
      _error = null;
      _notFound = false;
    });

    // 1) Cache SQLite kalau sudah difavoritkan (bisa offline).
    final cached = favorites.find(_song.trackId)?.lyrics;
    if (cached != null && cached.isNotEmpty) {
      setState(() {
        _lyrics = cached;
        _loading = false;
      });
      _prepareRoman(cached);
      return;
    }

    // 2) Kalau belum ada, ambil dari LRCLIB.
    try {
      final lyrics = await LrclibService.instance.findLyrics(_song);
      if (!mounted) return;
      if (lyrics == null) {
        setState(() {
          _notFound = true;
          _loading = false;
        });
        return;
      }
      setState(() {
        _lyrics = lyrics;
        _loading = false;
      });
      favorites.cacheLyrics(_song.trackId, lyrics);
      _prepareRoman(lyrics);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _prepareRoman(String lyrics) async {
    if (!ScriptDetector.needsRomanization(lyrics)) return;
    setState(() {
      _romanLoading = true;
      _romanFailed = false;
    });
    try {
      final result = await RomanizerService.romanizeLines(lyrics.split(RegExp(r'\r?\n')));
      if (!mounted) return;
      setState(() {
        _roman = result;
        _romanLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _romanLoading = false;
        _romanFailed = true;
      });
    }
  }

  Future<void> _toggleFavorite() async {
    final favorites = context.read<FavoritesProvider>();
    final wasFav = favorites.isFavorite(_song.trackId);
    await favorites.toggle(_song.copyWith(lyrics: _lyrics));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(wasFav ? 'Dihapus dari favorit' : 'Masuk favorit'),
        duration: const Duration(seconds: 2),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final isFav = context
        .select<FavoritesProvider, bool>((p) => p.isFavorite(_song.trackId));
    final lines = _lyrics?.split(RegExp(r'\r?\n')) ?? const <String>[];
    final script = _lyrics == null ? null : ScriptDetector.detect(_lyrics!);

    return Scaffold(
      body: AppBackground(
        child: Stack(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 780),
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    // ---- Header: warna dari cover, video/cover, judul ----
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [_tint, Colors.transparent],
                        ),
                      ),
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          // 60 di atas = ruang untuk tombol kembali/favorit yang melayang
                          padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                          child: Column(
                            children: [
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 560),
                                  child: _hero(),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(_song.title,
                                  textAlign: TextAlign.center,
                                  style: display(26, weight: FontWeight.w700, height: 1.15)),
                              const SizedBox(height: 4),
                              Text(_song.artist,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.75),
                                      fontSize: 15)),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // ---- Info lagu ----
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: LayoutBuilder(builder: (context, c) {
                        final w = (c.maxWidth - 8) / 2;
                        final items = <(String, String)>[
                          ('Album', _song.album),
                          ('Rilis', formatDate(_song.releaseDate)),
                          ('Genre', _song.genre),
                          ('Durasi', formatDuration(_song.durationMs)),
                        ].where((e) => e.$2.isNotEmpty && e.$2 != '-').toList();
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final it in items)
                              SizedBox(
                                width: w,
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface.withValues(alpha: 0.9),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(it.$1,
                                          style: const TextStyle(
                                              color: AppColors.muted, fontSize: 11.5)),
                                      const SizedBox(height: 2),
                                      Text(it.$2,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 13.5)),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        );
                      }),
                    ),

                    // ---- Lirik ----
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 28, 20, 40),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text('Lirik', style: display(24, weight: FontWeight.w700)),
                              const SizedBox(width: 10),
                              if (script != null)
                                Container(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(script,
                                      style: const TextStyle(
                                          color: AppColors.accent,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600)),
                                ),
                              const Spacer(),
                              if (_lyrics != null) ...[
                                IconButton(
                                  tooltip: 'Salin lirik',
                                  icon: const Icon(Icons.copy_outlined,
                                      size: 20, color: AppColors.muted),
                                  onPressed: () {
                                    Clipboard.setData(ClipboardData(text: _lyrics!));
                                    ScaffoldMessenger.of(context)
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                          const SnackBar(content: Text('Lirik disalin')));
                                  },
                                ),
                                // Mode baca: layar penuh, huruf besar, auto-scroll.
                                TextButton.icon(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ReaderScreen(
                                          song: _song, lyrics: _lyrics!, romanized: _roman),
                                    ),
                                  ),
                                  icon: const Icon(Icons.auto_stories_outlined, size: 18),
                                  label: const Text('Mode baca'),
                                ),
                              ],
                            ],
                          ),
                          if (_lyrics != null && ScriptDetector.needsRomanization(_lyrics!))
                            _romanizationBar(),
                          const SizedBox(height: 16),
                          _lyricsBody(lines),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ---- Tombol kembali & favorit: melayang, ikut terlihat saat scroll ----
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 780),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                      child: Row(
                        children: [
                          _RoundButton(
                            icon: Icons.arrow_back,
                            tooltip: 'Kembali',
                            onTap: () => Navigator.maybePop(context),
                          ),
                          const Spacer(),
                          _RoundButton(
                            icon: isFav ? Icons.favorite : Icons.favorite_border,
                            color: isFav ? AppColors.accent : AppColors.text,
                            tooltip: isFav ? 'Hapus dari favorit' : 'Tambah ke favorit',
                            onTap: _toggleFavorite,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Video resmi kalau ada (lyric video dulu, lalu MV), kalau tidak cover album.
  Widget _hero() {
    final v = _video;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: v != null
          ? _VideoHero(key: ValueKey(v.videoId), video: v)
          : _AlbumHero(
              key: const ValueKey('album'),
              url: _song.artworkLarge,
              searching: _videoLoading && AppConfig.hasYoutubeKey,
            ),
    );
  }

  Widget _romanizationBar() {
    String? status;
    if (_romanLoading) status = 'Menyiapkan romanisasi, tunggu sebentar...';
    if (_romanFailed) status = 'Romanisasi gagal dimuat.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Row(
            children: [
              const Icon(Icons.translate, size: 20, color: AppColors.accent),
              const SizedBox(width: 12),
              const Expanded(child: Text('Tampilkan romanisasi')),
              Switch(value: _showRoman, onChanged: (v) => setState(() => _showRoman = v)),
            ],
          ),
        ),
        if (status != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4),
            child: Row(
              children: [
                if (_romanLoading)
                  const SizedBox(
                      width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                if (_romanLoading) const SizedBox(width: 8),
                Text(status, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                if (_romanFailed)
                  TextButton(
                      onPressed: () => _prepareRoman(_lyrics!), child: const Text('Coba lagi')),
              ],
            ),
          ),
      ],
    );
  }

  Widget _lyricsBody(List<String> lines) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return SizedBox(height: 220, child: ErrorView(message: _error!, onRetry: _loadLyrics));
    }
    if (_notFound) {
      return const SizedBox(
        height: 220,
        child: EmptyView(
          icon: Icons.lyrics_outlined,
          title: 'Lirik belum tersedia',
          subtitle: 'Lagu ini belum ada di database LRCLIB.',
        ),
      );
    }
    return LyricsView(lines: lines, romanized: _roman, showRoman: _showRoman);
  }
}

class _AlbumHero extends StatelessWidget {
  final String url;
  final bool searching;
  const _AlbumHero({super.key, required this.url, required this.searching});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 12)),
            ],
          ),
          child: Cover(url: url, size: 210, radius: 18),
        ),
        if (searching)
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2)),
                SizedBox(width: 8),
                Text('Mencari video resmi...',
                    style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
      ],
    );
  }
}

class _VideoHero extends StatelessWidget {
  final VideoInfo video;
  const _VideoHero({super.key, required this.video});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => launchUrl(Uri.parse(video.url), mode: LaunchMode.externalApplication),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 12)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                VideoThumb(videoId: video.videoId),
                Center(
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: const BoxDecoration(color: Color(0x99000000), shape: BoxShape.circle),
                    child: const Icon(Icons.play_arrow_rounded, size: 34, color: Colors.white),
                  ),
                ),
                Positioned(
                  left: 10,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xB3000000),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.smart_display_outlined, size: 15, color: AppColors.accent),
                        const SizedBox(width: 6),
                        Text(video.label,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color color;
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color = AppColors.text,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xAA0E0E12),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 44, height: 44, child: Icon(icon, color: color, size: 22)),
        ),
      ),
    );
  }
}

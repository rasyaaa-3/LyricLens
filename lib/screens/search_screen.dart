import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/song.dart';
import '../services/history_store.dart';
import '../services/itunes_service.dart';
import '../theme.dart';
import '../widgets/cover.dart';
import '../widgets/song_tile.dart';
import '../widgets/state_views.dart';
import 'detail_screen.dart';

/// Halaman 2: cari lagu (iTunes Search API) + riwayat pencarian (SharedPreferences).
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  Future<List<Song>>? _future;
  List<String> _history = [];

  static const _suggestions = ['Lemon Kenshi Yonezu', 'Dynamite BTS', 'Despacito', 'Kalinka'];

  @override
  void initState() {
    super.initState();
    HistoryStore.load().then((h) {
      if (mounted) setState(() => _history = h);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _lastQuery = '';
  DateTime _lastSubmit = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> _submit(String raw) async {
    final q = raw.trim();
    if (q.isEmpty) return;
    // Enter bisa memicu dua jalur (tombol Enter dan aksi "search"), cegah pencarian ganda.
    final now = DateTime.now();
    if (q == _lastQuery && now.difference(_lastSubmit).inMilliseconds < 600) return;
    _lastQuery = q;
    _lastSubmit = now;
    FocusScope.of(context).unfocus();
    _controller.text = q;
    // PENTING: callback setState harus blok biasa. Kalau ditulis `() => _future = ...`
    // callback-nya mengembalikan Future, dan Flutter (mode debug) melempar error
    // sehingga layar TIDAK digambar ulang sampai ada klik berikutnya.
    setState(() {
      _future = ItunesService.instance.search(q);
    });
    final h = await HistoryStore.add(q);
    if (mounted) setState(() => _history = h);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Text('Cari lirik', style: display(30, weight: FontWeight.w700)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                // Focus ini menangkap tombol Enter dari keyboard PC.
                child: Focus(
                  onKeyEvent: (node, event) {
                    if (event is KeyDownEvent &&
                        (event.logicalKey == LogicalKeyboardKey.enter ||
                            event.logicalKey == LogicalKeyboardKey.numpadEnter)) {
                      _submit(_controller.text);
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _submit,
                    onChanged: (v) {
                      if (v.isEmpty) _future = null;
                      setState(() {});
                    },
                    decoration: InputDecoration(
                      hintText: 'Contoh: Drop Dead',
                      // Ikon cari ada di KANAN dan bisa ditekan.
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_controller.text.isNotEmpty)
                            IconButton(
                              tooltip: 'Hapus',
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _controller.clear();
                                setState(() => _future = null);
                              },
                            ),
                          IconButton(
                            tooltip: 'Cari',
                            icon: const Icon(Icons.search, color: AppColors.accent),
                            onPressed: () => _submit(_controller.text),
                          ),
                          const SizedBox(width: 4),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(child: _future == null ? _idleView() : _resultView()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        child: Text(text, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
      );

  Widget _resultView() {
    return FutureBuilder<List<Song>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return ErrorView(
              message: snap.error.toString(), onRetry: () => _submit(_controller.text));
        }
        final songs = snap.data ?? [];
        if (songs.isEmpty) {
          return const EmptyView(
            icon: Icons.search_off,
            title: 'Lagu tidak ditemukan',
            subtitle: 'Coba tambahkan nama artis atau ejaan judul yang lain.',
          );
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _label('Paling cocok'),
            _TopResult(song: songs.first),
            if (songs.length > 1) ...[
              const SizedBox(height: 8),
              _label('Hasil lain'),
              for (final s in songs.skip(1)) SongTile(song: s),
            ],
          ],
        );
      },
    );
  }

  Widget _idleView() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        if (_history.isNotEmpty) ...[
          Row(
            children: [
              Text('Pencarian terakhir', style: display(17)),
              const Spacer(),
              TextButton(
                onPressed: () async {
                  await HistoryStore.clear();
                  setState(() => _history = []);
                },
                child: const Text('Hapus semua'),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final h in _history)
                InputChip(
                  label: Text(h),
                  backgroundColor: AppColors.surface,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  onPressed: () => _submit(h),
                  onDeleted: () async {
                    final list = await HistoryStore.remove(h);
                    setState(() => _history = list);
                  },
                ),
            ],
          ),
          const SizedBox(height: 24),
        ],
        Text('Coba cari', style: display(17)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final s in _suggestions)
              ActionChip(
                label: Text(s),
                backgroundColor: AppColors.bg,
                side: const BorderSide(color: AppColors.surfaceHigh),
                shape: const StadiumBorder(),
                onPressed: () => _submit(s),
              ),
          ],
        ),
      ],
    );
  }
}

class _TopResult extends StatelessWidget {
  final Song song;
  const _TopResult({required this.song});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => openSong(context, song),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Cover(url: song.artworkUrl, size: 84, radius: 14),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(song.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: display(18, weight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 8),
                      Text(
                        [song.year, song.genre].where((e) => e.isNotEmpty && e != '-').join(' · '),
                        style: const TextStyle(color: AppColors.accent, fontSize: 12),
                      ),
                    ],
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

import 'dart:async';

import 'package:flutter/material.dart';

import '../models/song.dart';
import '../theme.dart';
import '../widgets/app_background.dart';
import '../widgets/lyrics_view.dart';
import '../widgets/state_views.dart';

/// Halaman 4: Mode baca. Lirik layar penuh di tengah dengan huruf besar,
/// ukuran huruf bisa diatur, dan AUTO-SCROLL dengan kecepatan yang bisa diatur,
/// jadi lirik jalan sendiri saat lu bernyanyi tanpa harus menggulir.
class ReaderScreen extends StatefulWidget {
  final Song song;
  final String lyrics;
  final List<String?>? romanized;
  const ReaderScreen({super.key, required this.song, required this.lyrics, this.romanized});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final _sc = ScrollController();
  Timer? _timer;

  double _size = 26;
  double _speed = 3; // 1 (pelan) sampai 8 (cepat)
  bool _roman = true;
  bool _playing = false;

  @override
  void dispose() {
    _timer?.cancel();
    _sc.dispose();
    super.dispose();
  }

  void _start() {
    if (_sc.hasClients && _sc.offset >= _sc.position.maxScrollExtent - 1) _sc.jumpTo(0);
    setState(() => _playing = true);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!_sc.hasClients) return;
      final max = _sc.position.maxScrollExtent;
      final next = _sc.offset + _speed * 0.5; // 0.5 px per tick x kecepatan
      if (next >= max) {
        _sc.jumpTo(max);
        _stop();
      } else {
        _sc.jumpTo(next);
      }
    });
  }

  void _stop() {
    _timer?.cancel();
    if (mounted) setState(() => _playing = false);
  }

  @override
  Widget build(BuildContext context) {
    final hasText = widget.lyrics.trim().isNotEmpty;
    final lines = widget.lyrics.split(RegExp(r'\r?\n'));

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                children: [
                  // ---- bar atas ----
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 12, 0),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Kembali',
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.maybePop(context),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(widget.song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: display(16)),
                              Text(widget.song.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                            ],
                          ),
                        ),
                        if (widget.romanized != null) ...[
                          const Text('Latin',
                              style: TextStyle(fontSize: 12, color: AppColors.muted)),
                          Switch(value: _roman, onChanged: (v) => setState(() => _roman = v)),
                        ],
                        IconButton(
                          tooltip: 'Ke awal lirik',
                          icon: const Icon(Icons.vertical_align_top),
                          onPressed: () {
                            if (_sc.hasClients) {
                              _sc.animateTo(0,
                                  duration: const Duration(milliseconds: 400),
                                  curve: Curves.easeOut);
                            }
                          },
                        ),
                      ],
                    ),
                  ),

                  // ---- lirik ----
                  Expanded(
                    child: !hasText
                        ? const EmptyView(
                            icon: Icons.lyrics_outlined,
                            title: 'Lirik kosong',
                            subtitle: 'Tidak ada lirik untuk ditampilkan.',
                          )
                        : SingleChildScrollView(
                            controller: _sc,
                            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                            child: Column(
                              children: [
                                LyricsView(
                                  lines: lines,
                                  romanized: widget.romanized,
                                  showRoman: _roman,
                                  fontSize: _size,
                                  centered: true,
                                  selectable: false,
                                ),
                                const SizedBox(height: 260), // ruang agar baris akhir bisa naik
                              ],
                            ),
                          ),
                  ),

                  // ---- kontrol ----
                  Container(
                    margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.text_decrease, size: 20, color: AppColors.muted),
                            Expanded(
                              child: Slider(
                                value: _size,
                                min: 16,
                                max: 44,
                                onChanged: (v) => setState(() => _size = v),
                              ),
                            ),
                            const Icon(Icons.text_increase, size: 20, color: AppColors.muted),
                          ],
                        ),
                        Row(
                          children: [
                            FilledButton.icon(
                              onPressed: hasText ? (_playing ? _stop : _start) : null,
                              icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                              label: Text(_playing ? 'Jeda' : 'Auto-scroll'),
                            ),
                            const SizedBox(width: 12),
                            const Icon(Icons.speed, size: 20, color: AppColors.muted),
                            Expanded(
                              child: Slider(
                                value: _speed,
                                min: 1,
                                max: 8,
                                divisions: 7,
                                label: '${_speed.round()}x',
                                onChanged: (v) => setState(() => _speed = v),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../models/song.dart';
import 'api_exception.dart';

/// Lirik dari LRCLIB (https://lrclib.net). Database terbuka, tanpa API key.
/// Pencarian lewat judul/artis, bukan lewat isi lirik.
class LrclibService {
  LrclibService._();
  static final LrclibService instance = LrclibService._();

  final Dio _dio = Dio(BaseOptions(
    baseUrl: 'https://lrclib.net/api',
    connectTimeout: const Duration(seconds: 12),
    receiveTimeout: const Duration(seconds: 12),
    responseType: ResponseType.plain,
    // Browser tidak mengizinkan set User-Agent (dan akan memicu preflight CORS).
    headers: kIsWeb ? null : {'User-Agent': 'LyricLens/1.0 (tugas praktikum Flutter)'},
  ));

  Future<List<Map<String, dynamic>>> _search(Map<String, dynamic> query) async {
    final data = await getJson(_dio, '/search', query: query);
    if (data is! List) return [];
    return data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  /// Mengembalikan lirik polos, atau null kalau tidak ada di LRCLIB.
  /// Mencoba beberapa kueri berurutan dari yang paling spesifik.
  Future<String?> findLyrics(Song song) async {
    final attempts = <Map<String, dynamic>>[
      {'track_name': song.title, 'artist_name': song.artist},
      {'track_name': song.searchTitle, 'artist_name': song.primaryArtist},
      {'q': '${song.primaryArtist} ${song.searchTitle}'},
    ];
    final tried = <String>{};
    for (final q in attempts) {
      if (!tried.add(q.toString())) continue;
      final best = _pickBest(await _search(q), song);
      if (best != null) return best;
    }
    return null;
  }

  /// Dari banyak versi rekaman, pilih yang punya lirik dan durasinya paling dekat
  /// dengan durasi lagu dari iTunes (supaya tidak salah ambil versi live/remix).
  String? _pickBest(List<Map<String, dynamic>> rows, Song song) {
    final withLyrics = rows
        .where((r) => ((r['plainLyrics'] as String?)?.trim().isNotEmpty ?? false))
        .toList();
    if (withLyrics.isEmpty) return null;

    final target = song.durationMs / 1000;
    if (target > 0) {
      double diff(Map<String, dynamic> r) =>
          (((r['duration'] as num?) ?? 0) - target).abs().toDouble();
      withLyrics.sort((a, b) => diff(a).compareTo(diff(b)));
    }
    return (withLyrics.first['plainLyrics'] as String).trim();
  }
}

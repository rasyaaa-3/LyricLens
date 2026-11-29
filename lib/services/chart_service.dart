import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../models/song.dart';
import 'api_exception.dart';

class ChartCountry {
  final String code; // kode storefront Apple
  final String name;
  const ChartCountry(this.code, this.name);
}

const chartCountries = [
  ChartCountry('id', 'Indonesia'),
  ChartCountry('us', 'Amerika'),
  ChartCountry('gb', 'Inggris'),
  ChartCountry('jp', 'Jepang'),
  ChartCountry('kr', 'Korea'),
  ChartCountry('mx', 'Meksiko'),
];

/// Lagu populer dari chart Apple Music. Tanpa API key.
///  - Android/iOS : feed marketing tools (rss.applemarketingtools.com)
///  - Web         : feed lama itunes.apple.com/{cc}/rss/topsongs, karena feed marketing
///                  tools tidak mengirim header CORS sehingga diblokir browser.
class ChartService {
  ChartService._();
  static final ChartService instance = ChartService._();

  final Dio _marketing = Dio(BaseOptions(
    baseUrl: 'https://rss.applemarketingtools.com',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    responseType: ResponseType.plain,
  ));

  final Dio _legacy = Dio(BaseOptions(
    baseUrl: 'https://itunes.apple.com',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    responseType: ResponseType.plain,
  ));

  // Cache di memori 10 menit per negara.
  final Map<String, ({DateTime at, List<Song> songs})> _cache = {};

  /// [country] = kode storefront Apple: id, us, jp, kr, dst.
  Future<List<Song>> mostPlayed(String country, {bool force = false}) async {
    final hit = _cache[country];
    if (!force && hit != null && DateTime.now().difference(hit.at).inMinutes < 10) {
      return hit.songs;
    }

    List<Song> songs;
    try {
      if (kIsWeb) {
        songs = await _fromLegacy(country);
      } else {
        try {
          songs = await _fromMarketing(country);
        } on ApiException {
          songs = await _fromLegacy(country); // cadangan kalau feed utama gagal
        }
      }
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Format data chart tidak dikenali.');
    }
    _cache[country] = (at: DateTime.now(), songs: songs);
    return songs;
  }

  Future<List<Song>> _fromMarketing(String cc) async {
    final data = await getJson(_marketing, '/api/v2/$cc/music/most-played/50/songs.json');
    final feed = data is Map ? data['feed'] : null;
    final results = (feed is Map ? feed['results'] : null) as List? ?? [];
    final songs = <Song>[];
    for (final raw in results.whereType<Map>()) {
      final s = Song.fromChart(Map<String, dynamic>.from(raw));
      if (s != null) songs.add(s);
    }
    return songs;
  }

  Future<List<Song>> _fromLegacy(String cc) async {
    final data = await getJson(_legacy, '/$cc/rss/topsongs/limit=50/json');
    final feed = data is Map ? data['feed'] : null;
    dynamic entries = feed is Map ? feed['entry'] : null;
    if (entries is Map) entries = [entries]; // satu hasil dikirim sebagai objek
    final songs = <Song>[];
    for (final raw in ((entries as List?) ?? const []).whereType<Map>()) {
      final s = _legacyEntry(Map<String, dynamic>.from(raw));
      if (s != null) songs.add(s);
    }
    return songs;
  }

  Song? _legacyEntry(Map<String, dynamic> e) {
    String? label(dynamic o) => o is Map ? o['label'] as String? : null;

    String? idStr;
    final idObj = e['id'];
    if (idObj is Map) {
      final attrs = idObj['attributes'];
      if (attrs is Map) idStr = attrs['im:id'] as String?;
      idStr ??= RegExp(r'[?&]i=(\d+)').firstMatch((idObj['label'] ?? '') as String)?.group(1);
    }
    final id = int.tryParse(idStr ?? '');
    if (id == null) return null;

    var art = '';
    final images = e['im:image'];
    if (images is List && images.isNotEmpty) art = label(images.last) ?? '';
    // Samakan pola ukuran supaya Song.artworkLarge bekerja untuk kedua sumber.
    art = art.replaceFirst(RegExp(r'\d+x\d+bb'), '100x100bb');

    var genre = '';
    final cat = e['category'];
    if (cat is Map && cat['attributes'] is Map) {
      genre = ((cat['attributes'] as Map)['label'] ?? '') as String;
    }
    if (genre == 'Music') genre = '';

    return Song(
      trackId: id,
      title: label(e['im:name']) ?? '',
      artist: label(e['im:artist']) ?? '',
      releaseDate: label(e['im:releaseDate']) ?? '',
      genre: genre,
      artworkUrl: art,
    );
  }
}

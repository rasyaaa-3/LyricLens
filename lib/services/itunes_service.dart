import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../models/song.dart';
import 'api_exception.dart';
import 'jsonp_stub.dart' if (dart.library.js_interop) 'jsonp_web.dart';

/// Pencarian lagu + metadata lengkap dari iTunes Search API. Tanpa API key.
/// Batas sekitar 20 request per menit.
///
/// Di web, API ini tidak mengirim header CORS, jadi dipanggil lewat JSONP.
class ItunesService {
  ItunesService._();
  static final ItunesService instance = ItunesService._();

  final Dio _dio = Dio(BaseOptions(
    baseUrl: 'https://itunes.apple.com',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    responseType: ResponseType.plain,
  ));

  Future<dynamic> _get(String path, Map<String, dynamic> query) async {
    if (!kIsWeb) return getJson(_dio, path, query: query);
    try {
      final uri = Uri.https(
          'itunes.apple.com', path, query.map((k, v) => MapEntry(k, '$v')));
      return await jsonpGet(uri);
    } on TimeoutException {
      throw ApiException('Koneksi timeout. Coba lagi.');
    } catch (_) {
      throw ApiException('Gagal terhubung ke iTunes. Periksa koneksi internet.');
    }
  }

  Future<List<Song>> search(String term) async {
    final data = await _get('/search', {
      'term': term,
      'media': 'music',
      'entity': 'song',
      'limit': 25,
    });
    final results = (data is Map ? data['results'] : null) as List? ?? [];

    final seen = <String>{};
    final songs = <Song>[];
    for (final raw in results.whereType<Map>()) {
      final j = Map<String, dynamic>.from(raw);
      if (j['kind'] != 'song' || j['trackId'] == null) continue;
      final song = Song.fromItunes(j);
      if (seen.add('${song.title}|${song.artist}'.toLowerCase())) songs.add(song);
    }
    return songs;
  }

  /// Melengkapi lagu dari chart (album, durasi, genre) berdasarkan ID iTunes-nya.
  Future<Song?> lookup(int trackId) async {
    final data = await _get('/lookup', {'id': trackId, 'entity': 'song'});
    final results = (data is Map ? data['results'] : null) as List? ?? [];
    for (final raw in results.whereType<Map>()) {
      final j = Map<String, dynamic>.from(raw);
      if (j['kind'] == 'song' && j['trackId'] != null) return Song.fromItunes(j);
    }
    return null;
  }
}

import 'dart:convert';

import 'package:dio/dio.dart';

import '../config.dart';
import '../models/song.dart';
import '../models/video_info.dart';
import 'api_exception.dart';
import 'db_helper.dart';

/// Mencari video resmi di YouTube Data API v3: prioritas Official Lyric Video,
/// kalau tidak ada pakai Official MV. Hasil (termasuk "tidak ketemu") di-cache di SQLite
/// karena kuota harian YouTube kecil (sekitar 100 pencarian per hari).
class VideoService {
  VideoService._();
  static final VideoService instance = VideoService._();

  static const _cacheTtl = Duration(days: 14);

  final Dio _dio = Dio(BaseOptions(
    baseUrl: 'https://www.googleapis.com/youtube/v3',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    responseType: ResponseType.plain,
  ));

  /// null = tidak ada video resmi (atau API key belum diisi). Melempar [ApiException]
  /// kalau kuota habis atau jaringan bermasalah.
  Future<VideoInfo?> find(Song song) async {
    final db = DbHelper.instance;
    final cached = await db.getVideoCache(song.trackId);
    if (cached != null &&
        DateTime.now().millisecondsSinceEpoch - cached.checkedAt < _cacheTtl.inMilliseconds) {
      return cached.info;
    }
    if (!AppConfig.hasYoutubeKey) return null;

    final base = '${song.primaryArtist} ${song.searchTitle}';
    var found = _choose(await _search('$base official lyric video'), song);
    found ??= _choose(await _search('$base official music video'), song);

    await db.saveVideoCache(song.trackId, found);
    return found;
  }

  Future<List<Map<String, dynamic>>> _search(String q) async {
    try {
      final res = await _dio.get<String>('/search', queryParameters: {
        'part': 'snippet',
        'type': 'video',
        'videoCategoryId': '10', // kategori Music
        'maxResults': 8,
        'q': q,
        'key': AppConfig.youtubeKey,
      });
      final data = jsonDecode(res.data ?? '{}');
      final items = (data is Map ? data['items'] : null) as List? ?? [];
      return items.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        throw ApiException('Kuota YouTube habis atau API key tidak valid.');
      }
      throw ApiException(mapDioError(e));
    }
  }

  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');

  static String _unescape(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&#39;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');

  static final _lyricRe = RegExp(r'lyric|歌詞|가사|letra|текст|слова', caseSensitive: false);
  static final _mvRe = RegExp(
      r'music video|official video|official m/?v|\bm/?v\b|videoclip|video oficial|clip officiel',
      caseSensitive: false);
  static final _badRe = RegExp(
      r'\b(cover|reaction|karaoke|instrumental|remix|sped up|slowed|nightcore|live|acoustic|tutorial|8d)\b',
      caseSensitive: false);

  /// Heuristik memilih video resmi dari hasil pencarian:
  /// judul harus memuat judul lagu, bukan cover/reaction/live dll, dan berasal dari
  /// kanal yang tampak resmi (nama artis, VEVO, Official, Records, Entertainment, Label)
  /// atau judulnya memuat kata "official".
  VideoInfo? _choose(List<Map<String, dynamic>> items, Song song) {
    final songN = _norm(song.searchTitle);
    final artistN = _norm(song.primaryArtist);
    VideoInfo? lyric;
    VideoInfo? mv;

    for (final item in items) {
      final id = (item['id'] is Map ? item['id']['videoId'] : null) as String?;
      final snippet = item['snippet'] is Map ? item['snippet'] as Map : const {};
      if (id == null) continue;

      final title = _unescape((snippet['title'] ?? '') as String);
      final channel = _norm((snippet['channelTitle'] ?? '') as String);
      final tl = title.toLowerCase();

      if (songN.isNotEmpty && !_norm(title).contains(songN)) continue;
      if (_badRe.hasMatch(tl) && !_badRe.hasMatch(song.title.toLowerCase())) continue;

      final officialChannel = (artistN.isNotEmpty && channel.contains(artistN)) ||
          channel.contains('vevo') ||
          channel.contains('official') ||
          channel.contains('records') ||
          channel.contains('entertainment') ||
          channel.contains('label');
      if (!officialChannel && !tl.contains('official')) continue;

      if (lyric == null && _lyricRe.hasMatch(tl)) {
        lyric = VideoInfo(videoId: id, kind: VideoKind.lyric, title: title);
      } else if (mv == null && _mvRe.hasMatch(tl)) {
        mv = VideoInfo(videoId: id, kind: VideoKind.mv, title: title);
      }
    }
    return lyric ?? mv;
  }
}

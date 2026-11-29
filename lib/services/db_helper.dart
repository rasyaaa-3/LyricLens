import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/song.dart';
import '../models/video_info.dart';

/// Local Storage utama. Tabel/koleksi:
///  - favorites   : lagu favorit + lirik hasil cache (bisa dibaca offline)
///  - video_cache : hasil pencarian video YouTube per lagu (hemat kuota API)
///
/// Android/iOS memakai SQLite (sqflite). Web tidak mendukung sqflite, jadi data yang
/// sama disimpan sebagai JSON di SharedPreferences (localStorage browser).
class DbHelper {
  DbHelper._();
  static final DbHelper instance = DbHelper._();

  // ---------------------------------------------------------------- SQLite
  Database? _db;
  Future<Database> get _database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'lyriclens.db');
    return openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE favorites (
            track_id     INTEGER PRIMARY KEY,
            title        TEXT    NOT NULL,
            artist       TEXT    NOT NULL,
            album        TEXT,
            release_date TEXT,
            genre        TEXT,
            artwork_url  TEXT,
            duration_ms  INTEGER,
            lyrics       TEXT,
            added_at     INTEGER NOT NULL
          )
        ''');
        await _createVideoCache(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createVideoCache(db);
      },
    );
  }

  static Future<void> _createVideoCache(Database db) => db.execute('''
        CREATE TABLE video_cache (
          track_id   INTEGER PRIMARY KEY,
          video_id   TEXT,
          kind       TEXT,
          title      TEXT,
          checked_at INTEGER NOT NULL
        )
      ''');

  // ------------------------------------------------------- web (localStorage)
  static const _webFavKey = 'web_favorites';
  static const _webVideoKey = 'web_video_cache';

  Future<List<Song>> _webFavorites() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_webFavKey);
    if (raw == null) return [];
    final list = (jsonDecode(raw) as List)
        .map((e) => Song.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();
    list.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return list;
  }

  Future<void> _webSaveFavorites(List<Song> songs) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_webFavKey, jsonEncode(songs.map((s) => s.toMap()).toList()));
  }

  Future<Map<String, dynamic>> _webVideos() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_webVideoKey);
    return raw == null ? {} : Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  // -------------------------------------------------------------- favorites
  Future<List<Song>> getAll() async {
    if (kIsWeb) return _webFavorites();
    final db = await _database;
    final rows = await db.query('favorites', orderBy: 'added_at DESC');
    return rows.map(Song.fromMap).toList();
  }

  Future<void> upsert(Song song) async {
    if (kIsWeb) {
      final list = await _webFavorites();
      list.removeWhere((s) => s.trackId == song.trackId);
      list.add(song);
      return _webSaveFavorites(list);
    }
    final db = await _database;
    await db.insert('favorites', song.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateLyrics(int trackId, String lyrics) async {
    if (kIsWeb) {
      final list = await _webFavorites();
      final i = list.indexWhere((s) => s.trackId == trackId);
      if (i < 0) return;
      list[i] = list[i].copyWith(lyrics: lyrics);
      return _webSaveFavorites(list);
    }
    final db = await _database;
    await db.update('favorites', {'lyrics': lyrics},
        where: 'track_id = ?', whereArgs: [trackId]);
  }

  Future<void> delete(int trackId) async {
    if (kIsWeb) {
      final list = await _webFavorites();
      list.removeWhere((s) => s.trackId == trackId);
      return _webSaveFavorites(list);
    }
    final db = await _database;
    await db.delete('favorites', where: 'track_id = ?', whereArgs: [trackId]);
  }

  // ------------------------------------------------------------ video cache
  Future<VideoCacheEntry?> getVideoCache(int trackId) async {
    Map<String, Object?>? r;
    if (kIsWeb) {
      final all = await _webVideos();
      final e = all['$trackId'];
      if (e == null) return null;
      r = Map<String, Object?>.from(e as Map);
    } else {
      final db = await _database;
      final rows = await db.query('video_cache', where: 'track_id = ?', whereArgs: [trackId]);
      if (rows.isEmpty) return null;
      r = rows.first;
    }
    final videoId = r['video_id'] as String?;
    final info = videoId == null
        ? null
        : VideoInfo(
            videoId: videoId,
            kind: r['kind'] == 'lyric' ? VideoKind.lyric : VideoKind.mv,
            title: (r['title'] as String?) ?? '',
          );
    return VideoCacheEntry(info, (r['checked_at'] as num).toInt());
  }

  Future<void> saveVideoCache(int trackId, VideoInfo? v) async {
    final row = {
      'track_id': trackId,
      'video_id': v?.videoId,
      'kind': v?.kind.name,
      'title': v?.title,
      'checked_at': DateTime.now().millisecondsSinceEpoch,
    };
    if (kIsWeb) {
      final all = await _webVideos();
      all['$trackId'] = row;
      final p = await SharedPreferences.getInstance();
      await p.setString(_webVideoKey, jsonEncode(all));
      return;
    }
    final db = await _database;
    await db.insert('video_cache', row, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}

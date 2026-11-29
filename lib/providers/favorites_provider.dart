import 'package:flutter/foundation.dart';

import '../models/song.dart';
import '../services/db_helper.dart';

/// State lagu favorit, selalu disinkronkan ke SQLite.
class FavoritesProvider extends ChangeNotifier {
  final DbHelper _db = DbHelper.instance;
  List<Song> _items = [];
  bool _loaded = false;

  List<Song> get items => List.unmodifiable(_items);
  bool get loaded => _loaded;

  Future<void> load() async {
    _items = await _db.getAll();
    _loaded = true;
    notifyListeners();
  }

  Song? find(int trackId) {
    for (final s in _items) {
      if (s.trackId == trackId) return s;
    }
    return null;
  }

  bool isFavorite(int trackId) => find(trackId) != null;

  Future<void> toggle(Song song) async {
    if (isFavorite(song.trackId)) {
      await remove(song);
    } else {
      await save(song.copyWith(addedAt: DateTime.now().millisecondsSinceEpoch));
    }
  }

  Future<void> save(Song song) async {
    await _db.upsert(song);
    final i = _items.indexWhere((e) => e.trackId == song.trackId);
    if (i >= 0) {
      _items[i] = song;
    } else {
      _items.insert(0, song);
    }
    notifyListeners();
  }

  Future<void> remove(Song song) async {
    await _db.delete(song.trackId);
    _items.removeWhere((e) => e.trackId == song.trackId);
    notifyListeners();
  }

  /// Simpan lirik ke cache kalau lagunya sudah difavoritkan.
  Future<void> cacheLyrics(int trackId, String lyrics) async {
    final s = find(trackId);
    if (s == null) return;
    await _db.updateLyrics(trackId, lyrics);
    final i = _items.indexWhere((e) => e.trackId == trackId);
    _items[i] = s.copyWith(lyrics: lyrics);
    notifyListeners();
  }
}

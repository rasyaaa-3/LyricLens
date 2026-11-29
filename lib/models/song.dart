/// Satu lagu. Metadata dari iTunes Search API, lirik dari LRCLIB.
class Song {
  final int trackId; // ID iTunes, jadi primary key di SQLite
  final String title;
  final String artist;
  final String album;
  final String releaseDate;
  final String genre;
  final String artworkUrl; // versi 100x100
  final int durationMs;

  // Terisi kalau lagu ada di favorit (cache offline)
  final String? lyrics;
  final int addedAt;

  const Song({
    required this.trackId,
    required this.title,
    required this.artist,
    this.album = '',
    this.releaseDate = '',
    this.genre = '',
    this.artworkUrl = '',
    this.durationMs = 0,
    this.lyrics,
    this.addedAt = 0,
  });

  String get year => releaseDate.length >= 4 ? releaseDate.substring(0, 4) : '-';

  /// Cover resolusi besar (iTunes menyediakan ukuran lewat pola URL).
  String get artworkLarge => artworkUrl.replaceAll('100x100bb', '600x600bb');

  /// Judul tanpa "(feat. ...)", "[Remastered]" atau " - Single" untuk pencarian lirik.
  String get searchTitle {
    var t = title.replaceAll(RegExp(r'\s*[\(\[].*?[\)\]]'), '');
    final dash = t.indexOf(' - ');
    if (dash > 0) t = t.substring(0, dash);
    return t.trim().isEmpty ? title : t.trim();
  }

  /// Artis utama (sebelum "&", "," atau "feat").
  String get primaryArtist {
    final parts = artist.split(RegExp(r'\s*(?:&|,|feat\.?|ft\.?)\s*', caseSensitive: false));
    return parts.first.trim().isEmpty ? artist : parts.first.trim();
  }

  /// Dari feed chart Apple Music (marketing tools RSS). Durasi & album belum ada,
  /// dilengkapi nanti lewat iTunes lookup saat halaman detail dibuka.
  static Song? fromChart(Map<String, dynamic> j) {
    final id = int.tryParse('${j['id']}');
    if (id == null) return null;
    final genres = (j['genres'] as List?)
            ?.whereType<Map>()
            .map((g) => (g['name'] ?? '') as String)
            .where((n) => n.isNotEmpty && n != 'Music')
            .toList() ??
        <String>[];
    return Song(
      trackId: id,
      title: (j['name'] ?? '') as String,
      artist: (j['artistName'] ?? '') as String,
      releaseDate: (j['releaseDate'] ?? '') as String,
      genre: genres.isEmpty ? '' : genres.first,
      artworkUrl: (j['artworkUrl100'] ?? '') as String,
    );
  }

  factory Song.fromItunes(Map<String, dynamic> j) => Song(
        trackId: (j['trackId'] as num).toInt(),
        title: (j['trackName'] ?? '') as String,
        artist: (j['artistName'] ?? '') as String,
        album: (j['collectionName'] ?? '') as String,
        releaseDate: (j['releaseDate'] ?? '') as String,
        genre: (j['primaryGenreName'] ?? '') as String,
        artworkUrl: (j['artworkUrl100'] ?? '') as String,
        durationMs: (j['trackTimeMillis'] as num?)?.toInt() ?? 0,
      );

  Map<String, Object?> toMap() => {
        'track_id': trackId,
        'title': title,
        'artist': artist,
        'album': album,
        'release_date': releaseDate,
        'genre': genre,
        'artwork_url': artworkUrl,
        'duration_ms': durationMs,
        'lyrics': lyrics,
        'added_at': addedAt,
      };

  factory Song.fromMap(Map<String, Object?> m) => Song(
        trackId: (m['track_id'] as num).toInt(),
        title: m['title'] as String,
        artist: m['artist'] as String,
        album: (m['album'] as String?) ?? '',
        releaseDate: (m['release_date'] as String?) ?? '',
        genre: (m['genre'] as String?) ?? '',
        artworkUrl: (m['artwork_url'] as String?) ?? '',
        durationMs: (m['duration_ms'] as num?)?.toInt() ?? 0,
        lyrics: m['lyrics'] as String?,
        addedAt: (m['added_at'] as num?)?.toInt() ?? 0,
      );

  Song copyWith({String? lyrics, int? addedAt}) => Song(
        trackId: trackId,
        title: title,
        artist: artist,
        album: album,
        releaseDate: releaseDate,
        genre: genre,
        artworkUrl: artworkUrl,
        durationMs: durationMs,
        lyrics: lyrics ?? this.lyrics,
        addedAt: addedAt ?? this.addedAt,
      );
}

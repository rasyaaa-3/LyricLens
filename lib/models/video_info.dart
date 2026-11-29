enum VideoKind { lyric, mv }

/// Video YouTube resmi untuk sebuah lagu (lyric video, atau MV kalau tidak ada).
class VideoInfo {
  final String videoId;
  final VideoKind kind;
  final String title;

  const VideoInfo({required this.videoId, required this.kind, this.title = ''});

  String get label => kind == VideoKind.lyric ? 'Official Lyric Video' : 'Official MV';
  String get url => 'https://www.youtube.com/watch?v=$videoId';
}

/// Hasil cache pencarian video. [info] null artinya sudah dicari tapi tidak ketemu
/// (disimpan juga supaya kuota YouTube yang kecil tidak terbuang untuk pencarian ulang).
class VideoCacheEntry {
  final VideoInfo? info;
  final int checkedAt;
  const VideoCacheEntry(this.info, this.checkedAt);
}

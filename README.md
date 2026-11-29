# LyricLens

Pencari lirik lagu. Beranda menampilkan lagu populer, ketik judul untuk mencari, lalu buka detail untuk melihat info lagu, **video resmi** (Official Lyric Video, atau Official MV kalau tidak ada), dan lirik. Lagu beraksara non-latin (Jepang, Korea, Mandarin, Rusia, Arab, Ibrani) diberi baris romanisasi di bawah tiap baris lirik asli.

**Opsi data: 3 (Public API + Local Storage)**

| Sumber | Fungsi | Key |
|---|---|---|
| Apple Music chart (rss.applemarketingtools.com) | lagu populer per negara | tidak perlu |
| iTunes Search API | cari lagu, metadata (artis, album, rilis, genre, durasi, cover) | tidak perlu |
| LRCLIB | lirik | tidak perlu |
| YouTube Data API v3 | video resmi untuk cover detail | **perlu** |
| Package `romanize` | romanisasi di dalam aplikasi | - |
| SQLite (sqflite) | favorit, cache lirik offline, cache hasil pencarian video | - |
| SharedPreferences | riwayat pencarian | - |

Tanpa YouTube key aplikasi tetap berjalan penuh, cover detail memakai cover album.

## Mendapatkan YouTube API key (gratis)
1. https://console.cloud.google.com, buat project baru.
2. APIs & Services > Library > aktifkan **YouTube Data API v3**.
3. APIs & Services > Credentials > Create credentials > API key.
4. Salin `dart_defines.example.json` menjadi `dart_defines.json` dan isi `YOUTUBE_KEY`. File ini ada di `.gitignore`, jangan di-commit.

Kuota default sekitar 100 pencarian per hari, makanya hasil pencarian video (termasuk yang tidak ketemu) di-cache 14 hari di SQLite.

## Cara menjalankan
1. `flutter create . --project-name lyriclens --org com.example`, lalu hapus `test/widget_test.dart`.
2. Android: tambahkan di `android/app/src/main/AndroidManifest.xml` sebelum tag `<application>`:
   `<uses-permission android:name="android.permission.INTERNET"/>`
3. `flutter pub get`
4. `flutter run --dart-define-from-file=dart_defines.json` (emulator/HP). Untuk web lihat bagian di bawah.

## Menjalankan versi web (Chrome di PC)
```
flutter run -d chrome --dart-define-from-file=dart_defines.json
```
Build untuk di-hosting: `flutter build web` (hasil di `build/web`).

Penyesuaian khusus web (otomatis lewat `kIsWeb`, tidak mengubah versi Android):
- **iTunes Search API** tidak mengirim header CORS, jadi dipanggil lewat **JSONP** (`services/jsonp_web.dart`).
- **Chart populer** memakai feed `itunes.apple.com/{negara}/rss/topsongs` karena feed marketing tools juga tidak CORS-open.
- **Penyimpanan**: sqflite tidak mendukung web, jadi favorit dan cache disimpan sebagai JSON di SharedPreferences (localStorage browser). Data di Android tetap di SQLite.

## Struktur
```
lib/
  main.dart                        navigasi bawah (Beranda, Cari, Favorit)
  config.dart                      baca YOUTUBE_KEY dari --dart-define
  theme.dart                       tema gelap + aksen lime
  models/                          song.dart, video_info.dart
  services/chart_service.dart      lagu populer
  services/itunes_service.dart     cari + lookup metadata
  services/lrclib_service.dart     lirik
  services/video_service.dart      video YouTube resmi + cache
  services/romanizer_service.dart  romanisasi
  services/db_helper.dart          SQLite (favorites, video_cache)
  services/history_store.dart      SharedPreferences
  providers/favorites_provider.dart
  screens/                         home, search, detail, reader, favorites
  widgets/                         app_background, cover, video_thumb, song_tile, lyrics_view, state_views
  utils/                           format, script_detector
```

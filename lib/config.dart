/// API key YouTube dibaca dari --dart-define supaya tidak hardcode di source code.
/// Tanpa key, aplikasi tetap jalan dan memakai cover album sebagai gantinya.
///
/// Jalankan:  flutter run --dart-define-from-file=dart_defines.json
class AppConfig {
  static const String youtubeKey = String.fromEnvironment('YOUTUBE_KEY');
  static bool get hasYoutubeKey => youtubeKey.isNotEmpty;
}

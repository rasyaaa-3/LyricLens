import 'package:romanize/romanize.dart';

import '../utils/script_detector.dart';

/// Mengubah baris lirik beraksara non-latin (Jepang, Korea, Mandarin, Rusia, Arab,
/// Ibrani) menjadi huruf latin. Diproses di dalam aplikasi, tanpa API.
class RomanizerService {
  /// Inisialisasi kamus (kuromoji/pinyin) cukup berat, jadi dipanggil hanya saat dibutuhkan.
  static Future<List<String?>> romanizeLines(List<String> lines) async {
    await TextRomanizer.ensureInitialized();
    return lines.map((line) {
      final text = line.trim();
      if (text.isEmpty || !ScriptDetector.lineNeedsRomanization(text)) return null;
      try {
        final out = TextRomanizer.romanize(text).trim();
        return (out.isEmpty || out == text) ? null : out;
      } catch (_) {
        return null; // satu baris gagal tidak boleh menggagalkan seluruh lirik
      }
    }).toList();
  }
}

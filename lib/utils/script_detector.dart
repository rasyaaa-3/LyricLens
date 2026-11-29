/// Mendeteksi aksara dominan pada lirik (untuk badge bahasa & keputusan romanisasi).
class ScriptDetector {
  static final _nonLatin = RegExp(
      r'[\u0400-\u04FF\u0590-\u05FF\u0600-\u06FF\u3040-\u30FF\u3400-\u4DBF\u4E00-\u9FFF\uAC00-\uD7AF\u1100-\u11FF]');

  /// True kalau teks mengandung aksara yang perlu dilatinkan.
  static bool needsRomanization(String text) => _nonLatin.hasMatch(text);

  static bool lineNeedsRomanization(String line) => _nonLatin.hasMatch(line);

  static String detect(String text) {
    int kana = 0, hangul = 0, han = 0, cyr = 0, arab = 0, heb = 0, latin = 0;
    for (final r in text.runes) {
      if ((r >= 0x3040 && r <= 0x30FF)) {
        kana++;
      } else if ((r >= 0xAC00 && r <= 0xD7AF) || (r >= 0x1100 && r <= 0x11FF)) {
        hangul++;
      } else if ((r >= 0x4E00 && r <= 0x9FFF) || (r >= 0x3400 && r <= 0x4DBF)) {
        han++;
      } else if (r >= 0x0400 && r <= 0x04FF) {
        cyr++;
      } else if (r >= 0x0600 && r <= 0x06FF) {
        arab++;
      } else if (r >= 0x0590 && r <= 0x05FF) {
        heb++;
      } else if ((r >= 0x41 && r <= 0x5A) || (r >= 0x61 && r <= 0x7A) || (r >= 0xC0 && r <= 0x24F)) {
        latin++;
      }
    }
    final scores = <String, int>{
      'Jepang': kana + (kana > 0 ? han : 0),
      'Korea': hangul,
      'Mandarin': kana == 0 ? han : 0,
      'Rusia/Cyrillic': cyr,
      'Arab': arab,
      'Ibrani': heb,
    };
    final top = scores.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final nonLatin = scores.values.fold<int>(0, (a, b) => a + b);
    if (nonLatin == 0 || nonLatin < (nonLatin + latin) * 0.2) return 'Aksara latin';
    return top.key;
  }
}

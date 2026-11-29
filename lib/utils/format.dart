const _bulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

/// "2020-03-20T07:00:00Z" -> "20 Maret 2020"
String formatDate(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return '-';
  return '${d.day} ${_bulan[d.month - 1]} ${d.year}';
}

/// 215000 ms -> "3:35"
String formatDuration(int ms) {
  if (ms <= 0) return '-';
  final total = (ms / 1000).round();
  final m = total ~/ 60;
  final s = (total % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

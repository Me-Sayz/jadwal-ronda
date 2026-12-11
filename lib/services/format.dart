/// Format angka dan tanggal untuk tampilan, tanpa package tambahan.
library;

/// 150000 -> "Rp150.000"
String formatRupiah(int nilai) {
  final s = nilai.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${nilai < 0 ? '-' : ''}Rp$buf';
}

const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _bulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// DateTime(2026, 12, 11) -> "Jumat, 11 Des 2026"
String formatTanggalPanjang(DateTime t) =>
    '${_hari[t.weekday - 1]}, ${t.day} ${_bulan[t.month - 1]} ${t.year}';

/// DateTime(2026, 12, 11) -> "11 Des 2026"
String formatTanggalPendek(DateTime t) =>
    '${t.day} ${_bulan[t.month - 1]} ${t.year}';

bool hariSama(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

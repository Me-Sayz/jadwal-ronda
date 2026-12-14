import '../models/jadwal_tugas.dart';
import 'format.dart';
import 'ronda_config.dart';

/// Aturan bonus notifikasi + teks yang dibagikan. Dart murni (tanpa
/// widget dan tanpa plugin), jadi bisa diuji dengan unit test.

/// Jam berapa pengingat muncul di hari ronda, misalnya 17.00.
/// Bisa diubah pengurus lewat menu "Jam pengingat" di dashboard.
class JamPengingat {
  const JamPengingat(this.jam, [this.menit = 0])
    : assert(jam >= 0 && jam < 24),
      assert(menit >= 0 && menit < 60);

  final int jam;
  final int menit;

  /// Bawaan sesuai RondaConfig (17.00).
  static const bawaan = JamPengingat(RondaConfig.jamPengingat);

  /// Format Indonesia: 17.00, 07.05.
  String get label =>
      '${jam.toString().padLeft(2, '0')}.${menit.toString().padLeft(2, '0')}';

  /// Untuk disimpan: "17:00".
  String simpan() => '$jam:$menit';

  /// Kebalikan [simpan]. Nilai rusak atau kosong -> jam bawaan.
  static JamPengingat baca(String? teks) {
    final bagian = teks?.split(':');
    if (bagian == null || bagian.length != 2) return bawaan;
    final j = int.tryParse(bagian[0]);
    final m = int.tryParse(bagian[1]);
    if (j == null || m == null || j < 0 || j > 23 || m < 0 || m > 59) {
      return bawaan;
    }
    return JamPengingat(j, m);
  }

  @override
  bool operator ==(Object other) =>
      other is JamPengingat && other.jam == jam && other.menit == menit;

  @override
  int get hashCode => Object.hash(jam, menit);
}

/// Waktu pengingat di hari ronda, misalnya 11 Des 2026 pukul 17.00.
DateTime waktuPengingat(
  DateTime tanggalRonda, [
  JamPengingat jam = JamPengingat.bawaan,
]) => DateTime(
  tanggalRonda.year,
  tanggalRonda.month,
  tanggalRonda.day,
  jam.jam,
  jam.menit,
);

/// Berapa malam ke depan yang pengingatnya dipasang sekaligus.
/// Tidak perlu semua (jadwal bisa sampai 365 malam): setiap kali aplikasi
/// dibuka atau jadwal berubah, daftar ini diperbarui lagi.
const maksPengingat = 14;

/// Daftar pengingat yang perlu dijadwalkan: malamKe -> waktu pengingat.
/// Hanya yang waktunya masih di depan [sekarang] (yang sudah lewat
/// tidak perlu dijadwalkan lagi), dan paling banyak [maks] malam terdekat.
Map<int, DateTime> daftarPengingat(
  List<JadwalTugas> jadwal,
  DateTime sekarang, {
  JamPengingat jam = JamPengingat.bawaan,
  int maks = maksPengingat,
}) {
  final semua = <int, DateTime>{};
  for (final j in jadwal) {
    final waktu = waktuPengingat(j.tanggal, jam);
    if (waktu.isAfter(sekarang)) semua[j.malamKe] = waktu;
  }
  final malam = semua.keys.toList()..sort();
  return {for (final m in malam.take(maks)) m: semua[m]!};
}

/// Isi notifikasi: daftar nama yang bertugas malam itu.
String teksPengingat(List<String> namaPetugas) =>
    '${namaPetugas.join(', ')}. Ketuk untuk melihat dan membagikan ke WA.';

/// Teks jadwal satu malam untuk dibagikan ke grup WhatsApp.
/// Tanda * membuat teks tebal di WhatsApp.
String teksBagikan({
  required int malamKe,
  required DateTime tanggal,
  required List<String> namaPetugas,
}) {
  final buf = StringBuffer()
    ..writeln('*Jadwal Ronda Malam ke-$malamKe*')
    ..writeln(formatTanggalPanjang(tanggal))
    ..writeln();
  for (var i = 0; i < namaPetugas.length; i++) {
    buf.writeln('${i + 1}. ${namaPetugas[i]}');
  }
  buf
    ..writeln()
    ..write(
      'Mohon hadir tepat waktu. Tidak hadir tanpa pengganti didenda '
      '${formatRupiah(RondaConfig.dendaTidakHadir)}.',
    );
  return buf.toString();
}

import '../models/jadwal_tugas.dart';
import 'format.dart';
import 'ronda_config.dart';

/// Aturan bonus notifikasi + teks yang dibagikan. Dart murni (tanpa
/// widget dan tanpa plugin), jadi bisa diuji dengan unit test.

/// Jam pengingat di hari ronda, misalnya 11 Des 2026 pukul 17.00.
DateTime waktuPengingat(DateTime tanggalRonda) => DateTime(
  tanggalRonda.year,
  tanggalRonda.month,
  tanggalRonda.day,
  RondaConfig.jamPengingat,
);

/// Daftar pengingat yang perlu dijadwalkan: malamKe -> waktu pengingat.
/// Hanya yang waktunya masih di depan [sekarang] (yang sudah lewat
/// tidak perlu dijadwalkan lagi).
Map<int, DateTime> daftarPengingat(
  List<JadwalTugas> jadwal,
  DateTime sekarang,
) {
  final hasil = <int, DateTime>{};
  for (final j in jadwal) {
    final waktu = waktuPengingat(j.tanggal);
    if (waktu.isAfter(sekarang)) hasil[j.malamKe] = waktu;
  }
  return hasil;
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

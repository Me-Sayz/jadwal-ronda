/// Semua angka aturan bisnis dikumpulkan di sini.
///
/// Saat demo, kalau dosen minta ubah aturan (misalnya denda jadi Rp75.000
/// atau 3 orang per malam), cukup ubah SATU baris di kelas ini, lalu
/// jalankan ulang `flutter test`.
class RondaConfig {
  RondaConfig._(); // tidak perlu dibuat objeknya, semua static.

  /// Jumlah anggota yang bertugas setiap malam.
  static const int anggotaPerMalam = 4;

  /// Denda (rupiah) kalau anggota tidak hadir tanpa pengganti.
  static const int dendaTidakHadir = 50000;

  /// Minimal anggota aktif supaya tidak ada yang bertugas dua malam
  /// berturut-turut. Dua malam berurutan butuh 2 x anggotaPerMalam orang
  /// yang berbeda, jadi angka ini otomatis ikut berubah.
  static int get minimalAnggotaAktif => 2 * anggotaPerMalam;

  /// Jam BAWAAN notifikasi pengingat (bonus) di HP pengurus, pada hari
  /// ronda. 17 berarti pukul 17.00. Pengurus bisa mengubahnya di aplikasi
  /// (menu "Jam pengingat"); angka ini dipakai sebelum pernah diubah.
  static const int jamPengingat = 17;
}

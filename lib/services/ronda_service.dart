import '../models/anggota.dart';
import '../models/jadwal_tugas.dart';
import '../models/permintaan_tukar.dart';
import 'format.dart';
import 'ronda_config.dart';

/// Dilempar kalau sebuah aksi melanggar aturan bisnis.
/// Layar cukup menangkapnya lalu menampilkan [pesan].
class AturanException implements Exception {
  final String pesan;
  const AturanException(this.pesan);

  @override
  String toString() => pesan;
}

/// Hasil pengecekan: valid, atau tidak valid beserta alasannya.
class HasilValidasi {
  final bool valid;
  final String? alasan;

  const HasilValidasi.ok() : valid = true, alasan = null;
  const HasilValidasi.gagal(String this.alasan) : valid = false;
}

/// SEMUA aturan bisnis ronda ada di sini. Dart murni: tidak ada widget,
/// tidak ada database. Karena itu gampang diuji dengan unit test.
class RondaService {
  const RondaService();

  // ---------------------------------------------------------------------
  // 0. Validasi data anggota (dipakai form, mengembalikan pesan error
  //    atau null kalau valid -- cocok untuk TextFormField.validator)
  // ---------------------------------------------------------------------

  String? validasiNama(String? nama) {
    final n = nama?.trim() ?? '';
    if (n.isEmpty) return 'Nama wajib diisi.';
    if (n.length < 3) return 'Nama minimal 3 huruf.';
    return null;
  }

  /// No HP Indonesia: diawali 08, total 10 sampai 13 angka.
  String? validasiNoHp(String? noHp) {
    final n = noHp?.trim() ?? '';
    if (n.isEmpty) return 'No HP wajib diisi.';
    if (!RegExp(r'^08\d{8,11}$').hasMatch(n)) {
      return 'No HP harus diawali 08 dan berisi 10-13 angka.';
    }
    return null;
  }

  /// Nomor urut harus angka >= 1 dan belum dipakai anggota lain.
  /// [idSendiri] diisi saat mengedit, supaya nomornya sendiri tidak
  /// dianggap bentrok.
  String? validasiUrutan(String? input, List<Anggota> semua, {int? idSendiri}) {
    final urutan = int.tryParse(input?.trim() ?? '');
    if (urutan == null) return 'Nomor urut wajib berupa angka.';
    if (urutan < 1) return 'Nomor urut minimal 1.';
    final bentrok = semua.any((a) => a.urutan == urutan && a.id != idSendiri);
    if (bentrok) return 'Nomor urut $urutan sudah dipakai anggota lain.';
    return null;
  }

  /// Anggota yang sudah masuk jadwal tidak boleh dihapus (riwayat
  /// kehadiran dan dendanya bisa hilang). Nonaktifkan saja.
  String? alasanTidakBisaHapus(int anggotaId, List<JadwalTugas> jadwal) {
    final dipakai = jadwal.any(
      (j) => j.anggotaId == anggotaId || j.penggantiId == anggotaId,
    );
    if (dipakai) {
      return 'Anggota sudah ada di jadwal. Nonaktifkan saja, '
          'atau buat ulang jadwal tanpa anggota ini.';
    }
    return null;
  }

  // ---------------------------------------------------------------------
  // 1. Rotasi jadwal
  // ---------------------------------------------------------------------

  /// Hanya anggota aktif, diurutkan berdasarkan nomor urut.
  List<Anggota> anggotaAktifTerurut(List<Anggota> semua) {
    final aktif = semua.where((a) => a.aktif).toList();
    aktif.sort((a, b) => a.urutan.compareTo(b.urutan));
    return aktif;
  }

  /// Membuat jadwal bergilir untuk [jumlahMalam] malam mulai [tanggalMulai].
  ///
  /// Rumus: malam ke-n (n mulai 0) diisi anggota di posisi
  ///   (n x anggotaPerMalam + i) mod jumlahAnggota,  i = 0..anggotaPerMalam-1
  ///
  /// Contoh 12 anggota, 4 per malam:
  ///   malam 1 -> posisi 0,1,2,3   (anggota 1-4)
  ///   malam 2 -> posisi 4,5,6,7   (anggota 5-8)
  ///   malam 3 -> posisi 8,9,10,11 (anggota 9-12)
  ///   malam 4 -> posisi 0,1,2,3   (kembali ke anggota 1-4)
  List<JadwalTugas> buatJadwal({
    required List<Anggota> anggota,
    required DateTime tanggalMulai,
    required int jumlahMalam,
  }) {
    final aktif = anggotaAktifTerurut(anggota);
    final minimal = RondaConfig.minimalAnggotaAktif;

    if (aktif.length < minimal) {
      throw AturanException(
        'Anggota aktif minimal $minimal orang (sekarang ${aktif.length}). '
        'Kalau kurang, pasti ada yang bertugas dua malam berturut-turut.',
      );
    }
    if (jumlahMalam < 1) {
      throw const AturanException('Jumlah malam minimal 1.');
    }
    if (aktif.any((a) => a.id == null)) {
      throw const AturanException('Semua anggota harus sudah tersimpan.');
    }

    final perMalam = RondaConfig.anggotaPerMalam;
    final hasil = <JadwalTugas>[];
    for (var n = 0; n < jumlahMalam; n++) {
      // DateTime(y, m, d + n) aman untuk pergantian bulan/tahun.
      final tanggal = DateTime(
        tanggalMulai.year,
        tanggalMulai.month,
        tanggalMulai.day + n,
      );
      for (var i = 0; i < perMalam; i++) {
        final posisi = (n * perMalam + i) % aktif.length;
        hasil.add(
          JadwalTugas(
            malamKe: n + 1, // disimpan mulai 1 supaya enak dibaca
            tanggal: tanggal,
            anggotaId: aktif[posisi].id!,
          ),
        );
      }
    }
    return hasil;
  }

  /// Berapa malam sampai pola jadwal berulang dari awal.
  /// 12 anggota, 4 per malam -> 3 malam.
  int panjangSiklus(int jumlahAnggota) {
    final perMalam = RondaConfig.anggotaPerMalam;
    return jumlahAnggota ~/ _fpb(jumlahAnggota, perMalam);
  }

  int _fpb(int a, int b) => b == 0 ? a : _fpb(b, a % b);

  /// Daftar malam (terurut) tempat [anggotaId] bertugas.
  List<int> malamTugasAnggota(List<JadwalTugas> jadwal, int anggotaId) {
    final malam =
        jadwal
            .where((j) => j.anggotaId == anggotaId)
            .map((j) => j.malamKe)
            .toSet()
            .toList()
          ..sort();
    return malam;
  }

  /// Semua baris jadwal di malam tertentu.
  List<JadwalTugas> tugasMalam(List<JadwalTugas> jadwal, int malamKe) =>
      jadwal.where((j) => j.malamKe == malamKe).toList();

  /// true kalau [anggotaId] bertugas di dua malam yang berurutan.
  bool adaMalamBerturut(List<JadwalTugas> jadwal, int anggotaId) {
    final malam = malamTugasAnggota(jadwal, anggotaId);
    for (var i = 1; i < malam.length; i++) {
      if (malam[i] - malam[i - 1] == 1) return true;
    }
    return false;
  }

  // ---------------------------------------------------------------------
  // 2. Tukar jadwal
  // ---------------------------------------------------------------------

  /// Cek apakah permintaan tukar boleh dijalankan.
  HasilValidasi validasiTukar(List<JadwalTugas> jadwal, PermintaanTukar p) {
    if (p.pemohonId == p.targetId) {
      return const HasilValidasi.gagal(
        'Tidak bisa tukar jadwal dengan diri sendiri.',
      );
    }
    if (!p.disetujuiKeduanya) {
      return const HasilValidasi.gagal(
        'Tukar jadwal harus disetujui kedua anggota.',
      );
    }

    final slotPemohon = _cariSlot(jadwal, p.pemohonId, p.malamPemohon);
    final slotTarget = _cariSlot(jadwal, p.targetId, p.malamTarget);
    if (slotPemohon == null) {
      return HasilValidasi.gagal(
        'Pemohon tidak bertugas di malam ke-${p.malamPemohon}.',
      );
    }
    if (slotTarget == null) {
      return HasilValidasi.gagal(
        'Target tidak bertugas di malam ke-${p.malamTarget}.',
      );
    }
    if (slotPemohon.status != StatusKehadiran.belumDicatat ||
        slotTarget.status != StatusKehadiran.belumDicatat) {
      return const HasilValidasi.gagal(
        'Jadwal yang kehadirannya sudah dicatat tidak bisa ditukar.',
      );
    }

    // Simulasikan tukarnya, lalu cek hasilnya.
    final setelah = _tukar(jadwal, p);

    for (final malam in {p.malamPemohon, p.malamTarget}) {
      final ids = tugasMalam(setelah, malam).map((j) => j.anggotaId).toList();
      if (ids.toSet().length != ids.length) {
        return HasilValidasi.gagal(
          'Ada anggota yang tercatat dua kali di malam ke-$malam.',
        );
      }
    }
    for (final id in [p.pemohonId, p.targetId]) {
      if (adaMalamBerturut(setelah, id)) {
        return const HasilValidasi.gagal(
          'Setelah ditukar, ada anggota yang bertugas dua malam '
          'berturut-turut.',
        );
      }
    }
    return const HasilValidasi.ok();
  }

  /// Jalankan tukar jadwal. Lempar [AturanException] kalau tidak valid.
  List<JadwalTugas> terapkanTukar(List<JadwalTugas> jadwal, PermintaanTukar p) {
    final hasil = validasiTukar(jadwal, p);
    if (!hasil.valid) throw AturanException(hasil.alasan!);
    return _tukar(jadwal, p);
  }

  JadwalTugas? _cariSlot(List<JadwalTugas> jadwal, int anggotaId, int malam) {
    for (final j in jadwal) {
      if (j.anggotaId == anggotaId && j.malamKe == malam) return j;
    }
    return null;
  }

  /// Pemohon pindah ke malam target, target pindah ke malam pemohon.
  List<JadwalTugas> _tukar(List<JadwalTugas> jadwal, PermintaanTukar p) {
    return jadwal.map((j) {
      if (j.anggotaId == p.pemohonId && j.malamKe == p.malamPemohon) {
        return j.copyWith(anggotaId: p.targetId);
      }
      if (j.anggotaId == p.targetId && j.malamKe == p.malamTarget) {
        return j.copyWith(anggotaId: p.pemohonId);
      }
      return j;
    }).toList();
  }

  // ---------------------------------------------------------------------
  // 3. Kehadiran
  // ---------------------------------------------------------------------

  /// Malam [tugas] sudah tiba (hari ini atau sudah lewat)?
  /// Kehadiran malam yang belum terjadi tidak boleh dicatat.
  bool sudahTiba(JadwalTugas tugas, DateTime sekarang) =>
      formatTanggal(tugas.tanggal).compareTo(formatTanggal(sekarang)) <= 0;

  /// Catat status kehadiran [tugas]. Mengembalikan baris yang sudah diubah.
  ///
  /// Aturan:
  /// - malamnya harus sudah tiba (tidak bisa mencatat malam besok),
  /// - denda yang sudah lunas tidak boleh berubah diam-diam,
  /// - "digantikan" wajib punya pengganti, bukan dirinya sendiri, dan
  ///   bukan orang yang malam itu sudah bertugas.
  JadwalTugas catatKehadiran({
    required List<JadwalTugas> jadwal,
    required JadwalTugas tugas,
    required StatusKehadiran status,
    required DateTime sekarang,
    int? penggantiId,
  }) {
    if (tugas.dendaLunas) {
      throw const AturanException(
        'Denda malam ini sudah lunas. Batalkan tanda lunas di Rekap Denda '
        'dulu kalau kehadirannya mau diubah.',
      );
    }
    if (status != StatusKehadiran.belumDicatat && !sudahTiba(tugas, sekarang)) {
      throw AturanException(
        'Malam ke-${tugas.malamKe} belum tiba. Kehadiran baru bisa dicatat '
        'mulai tanggal ${formatTanggal(tugas.tanggal)}.',
      );
    }
    if (status != StatusKehadiran.digantikan) {
      return tugas.copyWith(status: status, hapusPengganti: true);
    }
    if (penggantiId == null) {
      throw const AturanException('Pilih anggota pengganti dulu.');
    }
    if (penggantiId == tugas.anggotaId) {
      throw const AturanException('Pengganti tidak boleh anggota itu sendiri.');
    }
    final sudahBertugas = tugasMalam(
      jadwal,
      tugas.malamKe,
    ).any((j) => j.anggotaId == penggantiId || j.penggantiId == penggantiId);
    if (sudahBertugas) {
      throw const AturanException(
        'Pengganti sudah bertugas di malam yang sama.',
      );
    }
    return tugas.copyWith(status: status, penggantiId: penggantiId);
  }

  /// Malam sebelum/sesudah [malamKe] tempat [anggotaId] bertugas.
  /// Dipakai layar untuk memberi keterangan saat memilih pengganti
  /// (pengganti darurat tetap boleh, tapi pengurus perlu tahu).
  List<int> malamTugasBerdekatan(
    List<JadwalTugas> jadwal,
    int malamKe,
    int anggotaId,
  ) => [
    for (final m in [malamKe - 1, malamKe + 1])
      if (tugasMalam(jadwal, m).any(
        (j) =>
            (j.anggotaId == anggotaId &&
                j.status != StatusKehadiran.digantikan) ||
            j.penggantiId == anggotaId,
      ))
        m,
  ];

  // ---------------------------------------------------------------------
  // 4. Denda
  // ---------------------------------------------------------------------

  /// Denda untuk satu baris jadwal. Hanya "tidak hadir" yang didenda;
  /// "digantikan" tidak didenda karena ada pengganti.
  int dendaUntuk(JadwalTugas tugas) =>
      tugas.status == StatusKehadiran.tidakHadir
      ? RondaConfig.dendaTidakHadir
      : 0;

  /// Denda yang BELUM dibayar untuk satu baris jadwal.
  int sisaDendaUntuk(JadwalTugas tugas) =>
      tugas.dendaLunas ? 0 : dendaUntuk(tugas);

  /// Tandai denda [tugas] sudah dibayar (atau batalkan dengan
  /// [lunas] = false kalau salah tekan).
  JadwalTugas tandaiLunas(JadwalTugas tugas, {bool lunas = true}) {
    if (dendaUntuk(tugas) == 0) {
      throw const AturanException(
        'Hanya anggota yang tidak hadir tanpa pengganti yang punya denda.',
      );
    }
    return tugas.copyWith(dendaLunas: lunas);
  }

  /// Total denda satu anggota.
  int totalDendaAnggota(List<JadwalTugas> jadwal, int anggotaId) => jadwal
      .where((j) => j.anggotaId == anggotaId)
      .fold(0, (total, j) => total + dendaUntuk(j));

  /// Rekap: anggotaId -> total denda. Anggota tanpa denda tidak dimasukkan.
  Map<int, int> rekapDenda(List<JadwalTugas> jadwal) {
    final rekap = <int, int>{};
    for (final j in jadwal) {
      final d = dendaUntuk(j);
      if (d > 0) rekap[j.anggotaId] = (rekap[j.anggotaId] ?? 0) + d;
    }
    return rekap;
  }

  /// Rekap sisa: anggotaId -> denda yang belum dibayar.
  /// Anggota yang sudah lunas semua tidak dimasukkan.
  Map<int, int> rekapSisaDenda(List<JadwalTugas> jadwal) {
    final rekap = <int, int>{};
    for (final j in jadwal) {
      final d = sisaDendaUntuk(j);
      if (d > 0) rekap[j.anggotaId] = (rekap[j.anggotaId] ?? 0) + d;
    }
    return rekap;
  }

  /// Total seluruh denda (yang sudah dan belum dibayar).
  int totalDenda(List<JadwalTugas> jadwal) =>
      jadwal.fold(0, (total, j) => total + dendaUntuk(j));

  /// Total denda yang belum dibayar.
  int totalSisaDenda(List<JadwalTugas> jadwal) =>
      jadwal.fold(0, (total, j) => total + sisaDendaUntuk(j));

  /// Membuat jadwal baru menghapus jadwal lama beserta catatan dendanya.
  /// Supaya denda yang belum dibayar tidak hilang, jadwal baru ditolak
  /// selama masih ada sisa denda.
  String? alasanTidakBisaGantiJadwal(List<JadwalTugas> jadwalLama) {
    final sisa = totalSisaDenda(jadwalLama);
    if (sisa == 0) return null;
    return 'Masih ada denda belum lunas sebesar ${formatRupiah(sisa)}. '
        'Tandai lunas dulu di Rekap Denda supaya catatannya tidak hilang.';
  }
}

import 'package:flutter/foundation.dart';

import '../models/anggota.dart';
import '../models/jadwal_tugas.dart';
import '../models/permintaan_tukar.dart';
import 'database_service.dart';
import 'notifikasi_service.dart';
import 'pesan_ronda.dart';
import 'ronda_service.dart';

/// Penghubung antara layar, aturan bisnis, dan database.
///
/// Alurnya selalu sama:
///   layar memanggil method di sini
///   -> cek aturan lewat RondaService (kalau melanggar, lempar AturanException)
///   -> simpan lewat DatabaseService
///   -> muat ulang data dan notifyListeners() supaya layar ikut berubah.
class RondaProvider extends ChangeNotifier {
  RondaProvider(
    this._db, {
    this.service = const RondaService(),
    this.notifikasi,
    this.jam = DateTime.now,
    this._jamPengingat = JamPengingat.bawaan,
    this.simpanJamPengingat,
  });

  final DatabaseService _db;
  final RondaService service;

  /// Bonus pengingat. null di unit test (tidak ada HP/plugin).
  final NotifikasiService? notifikasi;

  /// Sumber "sekarang". Di test bisa diganti tanggal tetap.
  final DateTime Function() jam;

  /// Jam pengingat pilihan pengurus. Disimpan di HP lewat
  /// [simpanJamPengingat] (SharedPreferences, lihat main.dart).
  JamPengingat _jamPengingat;
  JamPengingat get jamPengingat => _jamPengingat;
  final Future<void> Function(JamPengingat jam)? simpanJamPengingat;

  /// Ganti jam pengingat: disimpan, lalu SEMUA pengingat yang terpasang
  /// dijadwalkan ulang ke jam baru.
  Future<void> ubahJamPengingat(JamPengingat baru) async {
    if (baru == _jamPengingat) return;
    _jamPengingat = baru;
    notifyListeners();
    await simpanJamPengingat?.call(baru);
    _perbaruiPengingat();
  }

  List<Anggota> _anggota = [];
  List<JadwalTugas> _jadwal = [];
  List<PermintaanTukar> _permintaan = [];

  bool _isLoading = false;
  String? _error;

  // Getter: layar hanya boleh MEMBACA, tidak mengubah list langsung.
  List<Anggota> get anggota => List.unmodifiable(_anggota);
  List<JadwalTugas> get jadwal => List.unmodifiable(_jadwal);
  List<PermintaanTukar> get permintaan => List.unmodifiable(_permintaan);
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<Anggota> get anggotaAktif => service.anggotaAktifTerurut(_anggota);

  // ------------------------------ Memuat -------------------------------

  /// Ambil semua data dari database. Dipanggil saat aplikasi dibuka
  /// dan setelah setiap perubahan.
  Future<void> muat() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _muatUlang();
    } catch (e) {
      _error = 'Gagal memuat data: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    _perbaruiPengingat();
  }

  Future<void> _muatUlang() async {
    _anggota = await _db.semuaAnggota();
    _jadwal = await _db.semuaJadwal();
    _permintaan = await _db.semuaPermintaan();
  }

  Future<void> _simpanLaluMuat(Future<void> Function() aksi) async {
    await aksi();
    await _muatUlang();
    notifyListeners();
    _perbaruiPengingat();
  }

  /// Jadwal atau jam pengingat berubah -> pengingat dijadwalkan ulang.
  ///
  /// Sengaja TIDAK ditunggu (tidak di-await): layar langsung selesai,
  /// pengingat diurus di belakang. Kalau pengurus mengetuk beberapa kali
  /// dengan cepat, penjadwalan tidak jalan bersamaan: yang sedang jalan
  /// diselesaikan dulu, lalu diulang SEKALI dengan data terbaru.
  bool _perluJadwalUlang = false;
  bool _sedangMenjadwalkan = false;

  void _perbaruiPengingat() {
    if (notifikasi == null) return;
    _perluJadwalUlang = true;
    if (!_sedangMenjadwalkan) _jalankanPenjadwalan();
  }

  Future<void> _jalankanPenjadwalan() async {
    _sedangMenjadwalkan = true;
    while (_perluJadwalUlang) {
      _perluJadwalUlang = false;
      try {
        await notifikasi!.jadwalkanUlang(
          daftarPengingat(_jadwal, jam(), jam: _jamPengingat),
          namaPetugasMalam,
        );
      } catch (e) {
        // Kegagalan notifikasi tidak boleh membuat aksi utama gagal.
        debugPrint('Gagal menjadwalkan pengingat: $e');
      }
    }
    _sedangMenjadwalkan = false;
  }

  // ------------------------------ Bantuan ------------------------------

  Anggota? anggotaById(int? id) {
    for (final a in _anggota) {
      if (a.id == id) return a;
    }
    return null;
  }

  String namaAnggota(int? id) => anggotaById(id)?.nama ?? '(terhapus)';

  /// Daftar nomor malam yang ada di jadwal: [1, 2, 3, ...].
  List<int> get daftarMalam =>
      _jadwal.map((j) => j.malamKe).toSet().toList()..sort();

  List<JadwalTugas> tugasMalam(int malamKe) =>
      service.tugasMalam(_jadwal, malamKe);

  /// Nama yang benar-benar bertugas malam itu. Kalau digantikan,
  /// yang ditulis nama penggantinya.
  List<String> namaPetugasMalam(int malamKe) => [
    for (final t in tugasMalam(malamKe))
      t.status == StatusKehadiran.digantikan
          ? '${namaAnggota(t.penggantiId)} (ganti ${namaAnggota(t.anggotaId)})'
          : namaAnggota(t.anggotaId),
  ];

  DateTime? tanggalMalam(int malamKe) {
    final t = tugasMalam(malamKe);
    return t.isEmpty ? null : t.first.tanggal;
  }

  /// Malam keberapa yang jatuh di [tanggal] (null kalau tidak ada).
  int? malamPadaTanggal(DateTime tanggal) {
    final kunci = formatTanggal(tanggal);
    for (final j in _jadwal) {
      if (formatTanggal(j.tanggal) == kunci) return j.malamKe;
    }
    return null;
  }

  /// Malam pertama yang tanggalnya hari ini atau setelahnya.
  int? malamBerikutnya(DateTime dari) {
    final hariIni = formatTanggal(dari);
    for (final malam in daftarMalam) {
      final t = tanggalMalam(malam)!;
      if (formatTanggal(t).compareTo(hariIni) >= 0) return malam;
    }
    return null;
  }

  /// Malam-malam tempat [anggotaId] bertugas.
  List<int> malamAnggota(int anggotaId) =>
      service.malamTugasAnggota(_jadwal, anggotaId);

  int get totalDenda => service.totalDenda(_jadwal);
  int get totalSisaDenda => service.totalSisaDenda(_jadwal);
  Map<int, int> get rekapDenda => service.rekapDenda(_jadwal);
  Map<int, int> get rekapSisaDenda => service.rekapSisaDenda(_jadwal);

  /// Baris "tidak hadir" milik [anggotaId] (yang punya denda), urut malam.
  List<JadwalTugas> dendaAnggota(int anggotaId) =>
      _jadwal
          .where((j) => j.anggotaId == anggotaId && service.dendaUntuk(j) > 0)
          .toList()
        ..sort((a, b) => a.malamKe.compareTo(b.malamKe));

  /// Malam ini sudah tiba, jadi kehadirannya boleh dicatat?
  bool bisaDicatat(int malamKe) {
    final t = tugasMalam(malamKe);
    return t.isNotEmpty && service.sudahTiba(t.first, jam());
  }

  /// Malam sebelah tempat [anggotaId] bertugas (untuk pilihan pengganti).
  List<int> malamTugasBerdekatan(int malamKe, int anggotaId) =>
      service.malamTugasBerdekatan(_jadwal, malamKe, anggotaId);

  List<PermintaanTukar> get permintaanMenunggu =>
      _permintaan.where((p) => p.status == StatusTukar.menunggu).toList();

  // ------------------------------ Anggota ------------------------------

  Future<void> tambahAnggota(Anggota a) => _simpanLaluMuat(() async {
    _cekAnggota(a);
    await _db.tambahAnggota(a);
  });

  Future<void> ubahAnggota(Anggota a) => _simpanLaluMuat(() async {
    _cekAnggota(a);
    await _db.ubahAnggota(a);
  });

  Future<void> hapusAnggota(Anggota a) => _simpanLaluMuat(() async {
    final alasan = service.alasanTidakBisaHapus(a.id!, _jadwal);
    if (alasan != null) throw AturanException(alasan);
    await _db.hapusAnggota(a.id!);
  });

  /// Cek ulang di sini juga (bukan cuma di form), supaya data
  /// yang masuk database pasti valid.
  void _cekAnggota(Anggota a) {
    final pesan =
        service.validasiNama(a.nama) ??
        service.validasiNoHp(a.noHp) ??
        service.validasiUrutan('${a.urutan}', _anggota, idSendiri: a.id);
    if (pesan != null) throw AturanException(pesan);
  }

  // ------------------------------- Jadwal -------------------------------

  /// Buat jadwal baru. Jadwal lama (beserta kehadiran dan permintaan
  /// tukarnya) diganti seluruhnya.
  Future<void> buatJadwal(DateTime tanggalMulai, int jumlahMalam) =>
      _simpanLaluMuat(() async {
        final alasan = service.alasanTidakBisaGantiJadwal(_jadwal);
        if (alasan != null) throw AturanException(alasan);
        final baru = service.buatJadwal(
          anggota: _anggota,
          tanggalMulai: tanggalMulai,
          jumlahMalam: jumlahMalam,
        );
        await _db.gantiJadwal(baru);
      });

  Future<void> catatKehadiran(
    JadwalTugas tugas,
    StatusKehadiran status, {
    int? penggantiId,
  }) => _simpanLaluMuat(() async {
    final hasil = service.catatKehadiran(
      jadwal: _jadwal,
      tugas: tugas,
      status: status,
      sekarang: jam(),
      penggantiId: penggantiId,
    );
    await _db.ubahJadwal(hasil);
  });

  /// Tandai denda sudah dibayar, atau batalkan ([lunas] = false).
  Future<void> tandaiLunas(JadwalTugas tugas, {bool lunas = true}) =>
      _simpanLaluMuat(
        () => _db.ubahJadwal(service.tandaiLunas(tugas, lunas: lunas)),
      );

  // --------------------------- Tukar jadwal ----------------------------

  /// Ajukan tukar. Langsung dicek terhadap aturan jadwal (seolah-olah
  /// sudah disetujui), supaya tukar yang pasti melanggar ditolak sejak awal.
  Future<void> ajukanTukar({
    required int pemohonId,
    required int malamPemohon,
    required int targetId,
    required int malamTarget,
  }) => _simpanLaluMuat(() async {
    final pt = PermintaanTukar(
      pemohonId: pemohonId,
      malamPemohon: malamPemohon,
      targetId: targetId,
      malamTarget: malamTarget,
    );
    final cek = service.validasiTukar(
      _jadwal,
      pt.copyWith(setujuPemohon: true, setujuTarget: true),
    );
    if (!cek.valid) throw AturanException(cek.alasan!);
    await _db.tambahPermintaan(pt);
  });

  /// Catat persetujuan salah satu pihak. Kalau keduanya sudah setuju,
  /// tukar langsung dijalankan. Kalau ternyata melanggar aturan
  /// (misalnya jadwal sudah berubah), permintaan ditandai ditolak.
  Future<void> setujuiTukar(
    PermintaanTukar pt, {
    bool pemohon = false,
    bool target = false,
  }) => _simpanLaluMuat(() async {
    var baru = pt.copyWith(
      setujuPemohon: pt.setujuPemohon || pemohon,
      setujuTarget: pt.setujuTarget || target,
    );
    if (!baru.disetujuiKeduanya) {
      await _db.ubahPermintaan(baru);
      return;
    }
    final cek = service.validasiTukar(_jadwal, baru);
    if (!cek.valid) {
      await _db.ubahPermintaan(baru.copyWith(status: StatusTukar.ditolak));
      await _muatUlang();
      notifyListeners();
      throw AturanException('Tukar ditolak: ${cek.alasan}');
    }
    final setelah = service.terapkanTukar(_jadwal, baru);
    final berubah = <JadwalTugas>[
      for (var i = 0; i < setelah.length; i++)
        if (setelah[i].anggotaId != _jadwal[i].anggotaId) setelah[i],
    ];
    baru = baru.copyWith(status: StatusTukar.disetujui);
    await _db.simpanTukar(berubah, baru);
  });

  Future<void> tolakTukar(PermintaanTukar pt) => _simpanLaluMuat(
    () => _db.ubahPermintaan(pt.copyWith(status: StatusTukar.ditolak)),
  );

  Future<void> hapusPermintaan(PermintaanTukar pt) =>
      _simpanLaluMuat(() => _db.hapusPermintaan(pt.id!));
}

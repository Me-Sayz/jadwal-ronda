import 'package:jadwal_ronda/models/anggota.dart';
import 'package:jadwal_ronda/models/jadwal_tugas.dart';
import 'package:jadwal_ronda/models/permintaan_tukar.dart';
import 'package:jadwal_ronda/services/database_service.dart';

/// Database palsu (cuma List di memori) untuk widget test.
/// Widget test berjalan di "waktu palsu", jadi lebih aman tanpa sqflite.
class FakeDatabaseService extends DatabaseService {
  final _anggota = <Anggota>[];
  var _jadwal = <JadwalTugas>[];
  final _permintaan = <PermintaanTukar>[];
  var _id = 0;

  @override
  Future<List<Anggota>> semuaAnggota() async =>
      [..._anggota]..sort((a, b) => a.urutan.compareTo(b.urutan));

  @override
  Future<Anggota> tambahAnggota(Anggota a) async {
    final baru = a.copyWith(id: ++_id);
    _anggota.add(baru);
    return baru;
  }

  @override
  Future<void> ubahAnggota(Anggota a) async =>
      _anggota[_anggota.indexWhere((x) => x.id == a.id)] = a;

  @override
  Future<void> hapusAnggota(int id) async =>
      _anggota.removeWhere((x) => x.id == id);

  @override
  Future<List<JadwalTugas>> semuaJadwal() async => [..._jadwal];

  @override
  Future<void> gantiJadwal(List<JadwalTugas> jadwalBaru) async {
    _permintaan.clear();
    _jadwal = [for (final j in jadwalBaru) j.copyWith(id: ++_id)];
  }

  @override
  Future<void> ubahJadwal(JadwalTugas j) async =>
      _jadwal[_jadwal.indexWhere((x) => x.id == j.id)] = j;

  @override
  Future<List<PermintaanTukar>> semuaPermintaan() async => [..._permintaan];

  @override
  Future<PermintaanTukar> tambahPermintaan(PermintaanTukar pt) async {
    final baru = pt.copyWith(id: ++_id);
    _permintaan.add(baru);
    return baru;
  }

  @override
  Future<void> ubahPermintaan(PermintaanTukar pt) async =>
      _permintaan[_permintaan.indexWhere((x) => x.id == pt.id)] = pt;

  @override
  Future<void> hapusPermintaan(int id) async =>
      _permintaan.removeWhere((x) => x.id == id);

  @override
  Future<void> simpanTukar(
    List<JadwalTugas> barisBerubah,
    PermintaanTukar pt,
  ) async {
    for (final j in barisBerubah) {
      await ubahJadwal(j);
    }
    await ubahPermintaan(pt);
  }
}

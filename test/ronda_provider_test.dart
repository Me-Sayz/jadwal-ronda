import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jadwal_ronda/models/anggota.dart';
import 'package:jadwal_ronda/models/jadwal_tugas.dart';
import 'package:jadwal_ronda/models/permintaan_tukar.dart';
import 'package:jadwal_ronda/services/database_service.dart';
import 'package:jadwal_ronda/services/notifikasi_service.dart';
import 'package:jadwal_ronda/services/pesan_ronda.dart';
import 'package:jadwal_ronda/services/ronda_provider.dart';
import 'package:jadwal_ronda/services/ronda_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Test ini memakai database sqflite SUNGGUHAN, tapi disimpan di memori
/// komputer (sqflite_common_ffi), jadi tidak butuh HP/emulator.
void main() {
  sqfliteFfiInit();

  late DatabaseService db;
  late RondaProvider provider;

  setUp(() async {
    db = DatabaseService(
      factoryKhusus: databaseFactoryFfi,
      pathKhusus: inMemoryDatabasePath,
    );
    // Jam dibuat tetap supaya hasil test tidak tergantung tanggal hari ini.
    provider = RondaProvider(db, jam: () => DateTime(2026, 12, 3, 22));
    await provider.muat();
  });

  tearDown(() => db.tutup());

  Future<void> isiAnggota(int jumlah) async {
    for (var i = 1; i <= jumlah; i++) {
      await provider.tambahAnggota(
        Anggota(
          nama: 'Anggota $i',
          noHp: '081200000${i.toString().padLeft(3, '0')}',
          urutan: i,
        ),
      );
    }
  }

  test('Data kosong saat pertama dibuka', () {
    expect(provider.isLoading, isFalse);
    expect(provider.error, isNull);
    expect(provider.anggota, isEmpty);
    expect(provider.jadwal, isEmpty);
  });

  test('CRUD anggota tersimpan di database', () async {
    await isiAnggota(2);
    expect(provider.anggota.length, 2);

    final a = provider.anggota.first;
    await provider.ubahAnggota(a.copyWith(nama: 'Wayan Sudirta'));

    // Provider baru dengan database yang sama = seperti app dibuka lagi.
    final dibukaLagi = RondaProvider(db);
    await dibukaLagi.muat();
    expect(dibukaLagi.anggota.first.nama, 'Wayan Sudirta');

    await provider.hapusAnggota(provider.anggota.last);
    expect(provider.anggota.length, 1);
  });

  test('Nomor urut dobel ditolak', () async {
    await isiAnggota(1);
    expect(
      () => provider.tambahAnggota(
        const Anggota(nama: 'Kadek', noHp: '081299999999', urutan: 1),
      ),
      throwsA(isA<AturanException>()),
    );
  });

  test('Buat jadwal, catat tidak hadir, total denda', () async {
    await isiAnggota(12);
    await provider.buatJadwal(DateTime(2026, 12, 1), 6);
    expect(provider.jadwal.length, 24); // 6 malam x 4 orang
    expect(provider.daftarMalam, [1, 2, 3, 4, 5, 6]);
    expect(provider.malamPadaTanggal(DateTime(2026, 12, 4)), 4);

    final tugas = provider.tugasMalam(1).first;
    await provider.catatKehadiran(tugas, StatusKehadiran.tidakHadir);
    expect(provider.totalDenda, 50000);

    // Anggota yang sudah masuk jadwal tidak bisa dihapus.
    final a = provider.anggotaById(tugas.anggotaId)!;
    expect(() => provider.hapusAnggota(a), throwsA(isA<AturanException>()));
  });

  test(
    'Tukar jadwal: ajukan, setujui target, jadwal tersimpan berubah',
    () async {
      await isiAnggota(12);
      await provider.buatJadwal(DateTime(2026, 12, 1), 6);
      final id1 = provider.anggota.firstWhere((a) => a.urutan == 1).id!;
      final id9 = provider.anggota.firstWhere((a) => a.urutan == 9).id!;

      await provider.ajukanTukar(
        pemohonId: id1,
        malamPemohon: 4,
        targetId: id9,
        malamTarget: 3,
      );
      final pt = provider.permintaanMenunggu.single;
      expect(pt.setujuTarget, isFalse);

      await provider.setujuiTukar(pt, target: true);
      expect(provider.permintaan.single.status, StatusTukar.disetujui);

      final dibukaLagi = RondaProvider(db);
      await dibukaLagi.muat();
      expect(dibukaLagi.service.malamTugasAnggota(dibukaLagi.jadwal, id1), [
        1,
        3,
      ]);
    },
  );

  test('Ajukan tukar yang melanggar aturan langsung ditolak', () async {
    await isiAnggota(12);
    await provider.buatJadwal(DateTime(2026, 12, 1), 6);
    final id1 = provider.anggota.firstWhere((a) => a.urutan == 1).id!;
    final id5 = provider.anggota.firstWhere((a) => a.urutan == 5).id!;

    expect(
      () => provider.ajukanTukar(
        pemohonId: id1,
        malamPemohon: 4,
        targetId: id5,
        malamTarget: 2,
      ),
      throwsA(isA<AturanException>()),
    );
    expect(provider.permintaan, isEmpty);
  });

  test(
    'Denda dilunasi, tersimpan, dan jadwal baru baru boleh setelah lunas',
    () async {
      await isiAnggota(12);
      await provider.buatJadwal(DateTime(2026, 12, 1), 6);

      // Malam 5 (5 Des) belum tiba menurut jam test (3 Des).
      expect(provider.bisaDicatat(3), isTrue);
      expect(provider.bisaDicatat(5), isFalse);

      final tugas = provider.tugasMalam(1).first;
      await provider.catatKehadiran(tugas, StatusKehadiran.tidakHadir);
      expect(provider.totalSisaDenda, 50000);
      expect(
        () => provider.buatJadwal(DateTime(2026, 12, 10), 6),
        throwsA(isA<AturanException>()),
      );

      final denda = provider.dendaAnggota(tugas.anggotaId).single;
      await provider.tandaiLunas(denda);
      expect(provider.totalDenda, 50000);
      expect(provider.totalSisaDenda, 0);

      // Tersimpan di database: dibuka ulang tetap lunas.
      final dibukaLagi = RondaProvider(db);
      await dibukaLagi.muat();
      expect(dibukaLagi.totalSisaDenda, 0);

      await provider.buatJadwal(DateTime(2026, 12, 10), 6);
      expect(provider.totalDenda, 0);
    },
  );

  test('Database versi 1 (APK lama) naik ke versi 2 tanpa kehilangan data', () async {
    final folder = Directory.systemTemp.createTempSync('ronda_');
    final path = '${folder.path}/lama.db';

    // Buat database persis seperti APK versi 1.0.0 (belum ada denda_lunas).
    final lama = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (d, _) async {
          await d.execute(
            'CREATE TABLE anggota (id INTEGER PRIMARY KEY AUTOINCREMENT, '
            'nama TEXT NOT NULL, no_hp TEXT NOT NULL, '
            'urutan INTEGER NOT NULL UNIQUE, aktif INTEGER NOT NULL DEFAULT 1)',
          );
          await d.execute(
            'CREATE TABLE jadwal_tugas (id INTEGER PRIMARY KEY AUTOINCREMENT, '
            'malam_ke INTEGER NOT NULL, tanggal TEXT NOT NULL, '
            'anggota_id INTEGER NOT NULL, status TEXT NOT NULL, '
            'pengganti_id INTEGER)',
          );
          await d.execute(
            'CREATE TABLE permintaan_tukar (id INTEGER PRIMARY KEY '
            'AUTOINCREMENT, pemohon_id INTEGER NOT NULL, malam_pemohon '
            'INTEGER NOT NULL, target_id INTEGER NOT NULL, malam_target '
            'INTEGER NOT NULL, setuju_pemohon INTEGER NOT NULL, '
            'setuju_target INTEGER NOT NULL, status TEXT NOT NULL)',
          );
        },
      ),
    );
    await lama.insert('anggota', {
      'nama': 'Wayan',
      'no_hp': '0812',
      'urutan': 1,
    });
    await lama.insert('jadwal_tugas', {
      'malam_ke': 1,
      'tanggal': '2026-12-01',
      'anggota_id': 1,
      'status': 'tidakHadir',
    });
    await lama.close();

    final baru = DatabaseService(
      factoryKhusus: databaseFactoryFfi,
      pathKhusus: path,
    );
    final jadwal = await baru.semuaJadwal();
    expect(jadwal.single.status, StatusKehadiran.tidakHadir);
    expect(jadwal.single.dendaLunas, isFalse);

    await baru.ubahJadwal(jadwal.single.copyWith(dendaLunas: true));
    expect((await baru.semuaJadwal()).single.dendaLunas, isTrue);

    await baru.tutup();
    folder.deleteSync(recursive: true);
  });

  test(
    'Ubah jam pengingat: tersimpan dan pengingat dijadwalkan ulang',
    () async {
      final notif = _NotifikasiPalsu();
      JamPengingat? tersimpan;
      final p = RondaProvider(
        db,
        notifikasi: notif,
        jam: () => DateTime(2026, 12, 3, 22),
        simpanJamPengingat: (j) async => tersimpan = j,
      );
      await p.muat();
      for (var i = 1; i <= 8; i++) {
        await p.tambahAnggota(
          Anggota(nama: 'Anggota $i', noHp: '08120000000$i', urutan: i),
        );
      }
      await p.buatJadwal(DateTime(2026, 12, 4), 3);
      await pumpEventQueue();
      expect(notif.terakhir!.values.first, DateTime(2026, 12, 4, 17));

      await p.ubahJamPengingat(const JamPengingat(19, 30));
      await pumpEventQueue();

      expect(p.jamPengingat, const JamPengingat(19, 30));
      expect(tersimpan, const JamPengingat(19, 30));
      expect(notif.terakhir!.keys, [1, 2, 3]);
      expect(notif.terakhir![1], DateTime(2026, 12, 4, 19, 30));
    },
  );
}

/// Pengganti plugin notifikasi: hanya mencatat apa yang dijadwalkan.
class _NotifikasiPalsu extends NotifikasiService {
  _NotifikasiPalsu() : super(onBukaMalam: (_) {});

  Map<int, DateTime>? terakhir;

  @override
  Future<void> jadwalkanUlang(
    Map<int, DateTime> pengingat,
    List<String> Function(int malamKe) namaPetugas,
  ) async => terakhir = pengingat;
}

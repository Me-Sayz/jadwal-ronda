import 'package:flutter_test/flutter_test.dart';
import 'package:jadwal_ronda/models/anggota.dart';
import 'package:jadwal_ronda/models/jadwal_tugas.dart';
import 'package:jadwal_ronda/models/permintaan_tukar.dart';
import 'package:jadwal_ronda/services/ronda_config.dart';
import 'package:jadwal_ronda/services/ronda_service.dart';

/// Bikin [jumlah] anggota aktif. id = nomor urut, supaya gampang dibaca:
/// anggota nomor 1 punya id 1, dst.
List<Anggota> buatAnggota(int jumlah) => List.generate(
  jumlah,
  (i) => Anggota(
    id: i + 1,
    nama: 'Anggota ${i + 1}',
    noHp: '0812000000${i + 1}',
    urutan: i + 1,
  ),
);

void main() {
  const service = RondaService();
  final mulai = DateTime(2026, 12, 1);

  List<JadwalTugas> jadwal(int jumlahAnggota, int jumlahMalam) =>
      service.buatJadwal(
        anggota: buatAnggota(jumlahAnggota),
        tanggalMulai: mulai,
        jumlahMalam: jumlahMalam,
      );

  group('Contoh uji dari soal (halaman 24)', () {
    test(
      '12 anggota: siklus 3 malam, anggota no. 1 bertugas malam 1, 4, 7',
      () {
        final j = jadwal(12, 9);

        expect(service.panjangSiklus(12), 3);
        expect(service.malamTugasAnggota(j, 1), [1, 4, 7]);
      },
    );

    test(
      'Tukar yang bikin anggota bertugas dua malam berturut-turut: ditolak',
      () {
        // 12 anggota: malam 1 = 1-4, malam 2 = 5-8, malam 3 = 9-12, malam 4 = 1-4.
        // Anggota 1 (malam 4) tukar dengan anggota 5 (malam 2).
        // Hasilnya anggota 1 bertugas malam 1 dan 2 -> berturut-turut.
        final j = jadwal(12, 6);
        const p = PermintaanTukar(
          pemohonId: 1,
          malamPemohon: 4,
          targetId: 5,
          malamTarget: 2,
          setujuPemohon: true,
          setujuTarget: true,
        );

        final hasil = service.validasiTukar(j, p);
        expect(hasil.valid, isFalse);
        expect(hasil.alasan, contains('berturut-turut'));
        expect(
          () => service.terapkanTukar(j, p),
          throwsA(isA<AturanException>()),
        );
      },
    );

    test('Tidak hadir 2 kali tanpa pengganti: denda Rp100.000', () {
      var j = jadwal(12, 6); // anggota 1 bertugas malam 1 dan 4
      j = j.map((t) {
        if (t.anggotaId == 1) {
          return t.copyWith(status: StatusKehadiran.tidakHadir);
        }
        return t;
      }).toList();

      expect(service.totalDendaAnggota(j, 1), 100000);
    });
  });

  group('Rotasi jadwal', () {
    test('Anggota aktif kurang dari 8 ditolak', () {
      expect(() => jadwal(6, 3), throwsA(isA<AturanException>()));
    });

    test('Anggota nonaktif tidak masuk jadwal dan tidak dihitung', () {
      final anggota = buatAnggota(9);
      anggota[8] = anggota[8].copyWith(aktif: false); // tinggal 8 aktif
      final j = service.buatJadwal(
        anggota: anggota,
        tanggalMulai: mulai,
        jumlahMalam: 4,
      );

      expect(j.any((t) => t.anggotaId == 9), isFalse);
    });

    test('Urutan mengikuti nomor urut, bukan urutan input', () {
      final anggota = buatAnggota(8).reversed.toList();
      final j = service.buatJadwal(
        anggota: anggota,
        tanggalMulai: mulai,
        jumlahMalam: 1,
      );

      expect(j.map((t) => t.anggotaId), [1, 2, 3, 4]);
    });

    test(
      '9 anggota: tiap malam 4 orang berbeda, tidak ada yang berturut-turut',
      () {
        final j = jadwal(9, 20);
        for (var malam = 1; malam <= 20; malam++) {
          final ids = service.tugasMalam(j, malam).map((t) => t.anggotaId);
          expect(ids.length, RondaConfig.anggotaPerMalam);
          expect(ids.toSet().length, RondaConfig.anggotaPerMalam);
        }
        for (var id = 1; id <= 9; id++) {
          expect(service.adaMalamBerturut(j, id), isFalse);
        }
      },
    );

    test('Tanggal tiap malam maju satu hari (termasuk ganti tahun)', () {
      final j = service.buatJadwal(
        anggota: buatAnggota(8),
        tanggalMulai: DateTime(2026, 12, 31),
        jumlahMalam: 2,
      );
      expect(service.tugasMalam(j, 2).first.tanggal, DateTime(2027, 1, 1));
    });
  });

  group('Tukar jadwal', () {
    test('Tukar yang valid diterima dan jadwal berubah', () {
      // Anggota 1 (malam 4) tukar dengan anggota 9 (malam 3).
      // Setelah tukar: anggota 1 di malam 1 dan 3, anggota 9 di malam 4 dan 6.
      final j = jadwal(12, 6);
      const p = PermintaanTukar(
        pemohonId: 1,
        malamPemohon: 4,
        targetId: 9,
        malamTarget: 3,
        setujuPemohon: true,
        setujuTarget: true,
      );

      expect(service.validasiTukar(j, p).valid, isTrue);
      final baru = service.terapkanTukar(j, p);
      expect(service.malamTugasAnggota(baru, 1), [1, 3]);
      expect(service.malamTugasAnggota(baru, 9), [4, 6]);
    });

    test('Belum disetujui target: ditolak', () {
      final j = jadwal(12, 6);
      const p = PermintaanTukar(
        pemohonId: 1,
        malamPemohon: 4,
        targetId: 9,
        malamTarget: 3,
      ); // setujuTarget default false

      expect(service.validasiTukar(j, p).valid, isFalse);
    });

    test('Tukar dengan diri sendiri: ditolak', () {
      final j = jadwal(12, 6);
      const p = PermintaanTukar(
        pemohonId: 1,
        malamPemohon: 1,
        targetId: 1,
        malamTarget: 4,
        setujuTarget: true,
      );

      expect(service.validasiTukar(j, p).valid, isFalse);
    });

    test('Tukar yang bikin nama dobel di satu malam: ditolak', () {
      // Anggota 1 (malam 1) tukar dengan anggota 2 (malam 4).
      // Anggota 1 sudah ada di malam 4 -> dobel.
      final j = jadwal(12, 6);
      const p = PermintaanTukar(
        pemohonId: 1,
        malamPemohon: 1,
        targetId: 2,
        malamTarget: 4,
        setujuTarget: true,
      );

      final hasil = service.validasiTukar(j, p);
      expect(hasil.valid, isFalse);
      expect(hasil.alasan, contains('dua kali'));
    });
  });

  group('Kehadiran dan denda', () {
    test('Digantikan tidak didenda', () {
      final j = jadwal(12, 3);
      final tugas = j.firstWhere((t) => t.anggotaId == 1);
      final hasil = service.catatKehadiran(
        jadwal: j,
        tugas: tugas,
        status: StatusKehadiran.digantikan,
        sekarang: mulai,
        penggantiId: 9, // anggota 9 tidak bertugas di malam 1
      );

      expect(hasil.penggantiId, 9);
      expect(service.dendaUntuk(hasil), 0);
    });

    test('Digantikan tanpa memilih pengganti: ditolak', () {
      final j = jadwal(12, 3);
      final tugas = j.first;

      expect(
        () => service.catatKehadiran(
          jadwal: j,
          tugas: tugas,
          status: StatusKehadiran.digantikan,
          sekarang: mulai,
        ),
        throwsA(isA<AturanException>()),
      );
    });

    test('Pengganti yang malam itu sudah bertugas: ditolak', () {
      final j = jadwal(12, 3);
      final tugas = j.firstWhere((t) => t.anggotaId == 1);

      expect(
        () => service.catatKehadiran(
          jadwal: j,
          tugas: tugas,
          status: StatusKehadiran.digantikan,
          sekarang: mulai,
          penggantiId: 2, // anggota 2 juga bertugas malam 1
        ),
        throwsA(isA<AturanException>()),
      );
    });

    test('Rekap denda per anggota dan total', () {
      // Anggota 1 tidak hadir 2x, anggota 5 tidak hadir 1x,
      // anggota 2 digantikan (tidak didenda), sisanya hadir.
      var j = jadwal(12, 6);
      j = j.map((t) {
        if (t.anggotaId == 1 || (t.anggotaId == 5 && t.malamKe == 2)) {
          return t.copyWith(status: StatusKehadiran.tidakHadir);
        }
        if (t.anggotaId == 2 && t.malamKe == 1) {
          return t.copyWith(status: StatusKehadiran.digantikan, penggantiId: 9);
        }
        return t.copyWith(status: StatusKehadiran.hadir);
      }).toList();

      expect(service.rekapDenda(j), {1: 100000, 5: 50000});
      expect(service.totalDenda(j), 150000);
    });
  });

  group('Kehadiran: tanggal dan pengganti', () {
    test('Kehadiran malam yang belum tiba: ditolak', () {
      final j = jadwal(12, 3);
      final malam2 = j.firstWhere((t) => t.malamKe == 2); // 2 Des

      expect(
        () => service.catatKehadiran(
          jadwal: j,
          tugas: malam2,
          status: StatusKehadiran.tidakHadir,
          sekarang: mulai, // masih 1 Des
        ),
        throwsA(isA<AturanException>()),
      );
      final hasil = service.catatKehadiran(
        jadwal: j,
        tugas: malam2,
        status: StatusKehadiran.tidakHadir,
        sekarang: DateTime(2026, 12, 2, 23, 30), // malam itu juga
      );
      expect(hasil.status, StatusKehadiran.tidakHadir);
    });

    test('Keterangan pengganti yang bertugas malam sebelah', () {
      final j = jadwal(12, 3);
      // Malam 1: anggota 1-4, malam 2: 5-8, malam 3: 9-12.
      expect(service.malamTugasBerdekatan(j, 1, 5), [2]);
      expect(service.malamTugasBerdekatan(j, 2, 9), [3]);
      expect(service.malamTugasBerdekatan(j, 1, 9), isEmpty);
    });
  });

  group('Pembayaran denda', () {
    // Contoh soal: anggota 1 tidak hadir 2 kali tanpa pengganti.
    List<JadwalTugas> duaKaliTidakHadir() => jadwal(12, 6)
        .map(
          (t) => t.anggotaId == 1
              ? t.copyWith(status: StatusKehadiran.tidakHadir)
              : t,
        )
        .toList();

    test('Tandai lunas: sisa berkurang, total denda tetap', () {
      final j = duaKaliTidakHadir();
      final pertama = j.firstWhere((t) => t.anggotaId == 1);
      final lunas = service.tandaiLunas(pertama);
      final setelah = [for (final t in j) t == pertama ? lunas : t];

      expect(service.totalDenda(setelah), 100000);
      expect(service.totalSisaDenda(setelah), 50000);
      expect(service.rekapSisaDenda(setelah), {1: 50000});

      // Batal lunas (salah tekan) mengembalikan sisa.
      final batal = service.tandaiLunas(lunas, lunas: false);
      expect(service.sisaDendaUntuk(batal), 50000);
    });

    test('Yang hadir tidak punya denda untuk dilunasi', () {
      final hadir = jadwal(12, 1).first.copyWith(status: StatusKehadiran.hadir);
      expect(() => service.tandaiLunas(hadir), throwsA(isA<AturanException>()));
    });

    test('Kehadiran yang dendanya sudah lunas tidak bisa diubah', () {
      final j = duaKaliTidakHadir();
      final lunas = service.tandaiLunas(j.firstWhere((t) => t.anggotaId == 1));
      expect(
        () => service.catatKehadiran(
          jadwal: j,
          tugas: lunas,
          status: StatusKehadiran.hadir,
          sekarang: DateTime(2026, 12, 31),
        ),
        throwsA(isA<AturanException>()),
      );
    });

    test('Jadwal baru ditolak selama masih ada denda belum lunas', () {
      final j = duaKaliTidakHadir();
      expect(service.alasanTidakBisaGantiJadwal(j), contains('Rp100.000'));

      final semuaLunas = [
        for (final t in j)
          t.status == StatusKehadiran.tidakHadir ? service.tandaiLunas(t) : t,
      ];
      expect(service.alasanTidakBisaGantiJadwal(semuaLunas), isNull);
    });
  });

  group('Validasi form anggota', () {
    test('Nama, no HP, dan nomor urut', () {
      final semua = buatAnggota(3);

      expect(service.validasiNama(''), isNotNull);
      expect(service.validasiNama('Wayan'), isNull);
      expect(service.validasiNoHp('12345'), isNotNull);
      expect(service.validasiNoHp('081234567890'), isNull);
      expect(service.validasiUrutan('abc', semua), isNotNull);
      expect(service.validasiUrutan('2', semua), contains('sudah dipakai'));
      expect(service.validasiUrutan('2', semua, idSendiri: 2), isNull);
      expect(service.validasiUrutan('4', semua), isNull);
    });
  });

  group('Model toMap / fromMap', () {
    test('Anggota, JadwalTugas, dan PermintaanTukar bolak-balik sama', () {
      const a = Anggota(
        id: 3,
        nama: 'Wayan',
        noHp: '0812',
        urutan: 3,
        aktif: false,
      );
      final a2 = Anggota.fromMap(a.toMap());
      expect(
        [a2.id, a2.nama, a2.noHp, a2.urutan, a2.aktif],
        [3, 'Wayan', '0812', 3, false],
      );

      final t = JadwalTugas(
        id: 7,
        malamKe: 2,
        tanggal: DateTime(2026, 12, 2),
        anggotaId: 3,
        status: StatusKehadiran.digantikan,
        penggantiId: 9,
      );
      final t2 = JadwalTugas.fromMap(t.toMap());
      expect(t.toMap()['tanggal'], '2026-12-02');
      expect(t.toMap()['denda_lunas'], 0);
      final lunas = JadwalTugas.fromMap(
        t
            .copyWith(status: StatusKehadiran.tidakHadir, dendaLunas: true)
            .toMap(),
      );
      expect(lunas.dendaLunas, isTrue);
      expect(
        [t2.malamKe, t2.tanggal, t2.status, t2.penggantiId],
        [2, DateTime(2026, 12, 2), StatusKehadiran.digantikan, 9],
      );

      const p = PermintaanTukar(
        id: 1,
        pemohonId: 1,
        malamPemohon: 4,
        targetId: 9,
        malamTarget: 3,
        setujuTarget: true,
        status: StatusTukar.disetujui,
      );
      final p2 = PermintaanTukar.fromMap(p.toMap());
      expect(p2.disetujuiKeduanya, isTrue);
      expect(p2.status, StatusTukar.disetujui);
    });
  });
}

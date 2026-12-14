import 'package:flutter_test/flutter_test.dart';
import 'package:jadwal_ronda/models/jadwal_tugas.dart';
import 'package:jadwal_ronda/services/format.dart';
import 'package:jadwal_ronda/services/pesan_ronda.dart';
import 'package:jadwal_ronda/services/ronda_config.dart';

void main() {
  group('Bonus: pengingat sore hari', () {
    test('Pengingat jatuh pada jam RondaConfig.jamPengingat di hari ronda', () {
      final w = waktuPengingat(DateTime(2026, 12, 11));
      expect(w, DateTime(2026, 12, 11, RondaConfig.jamPengingat));
    });

    test('Hanya malam yang pengingatnya belum lewat yang dijadwalkan', () {
      final jadwal = [
        for (var malam = 1; malam <= 3; malam++)
          JadwalTugas(
            malamKe: malam,
            tanggal: DateTime(2026, 12, 10 + malam), // 11, 12, 13 Des
            anggotaId: 1,
          ),
      ];
      // Sekarang 11 Des pukul 18.00 -> pengingat malam 1 (17.00) sudah lewat.
      final hasil = daftarPengingat(jadwal, DateTime(2026, 12, 11, 18));

      expect(hasil.keys, [2, 3]);
      expect(hasil[2], DateTime(2026, 12, 12, RondaConfig.jamPengingat));
    });

    test('Jadwal panjang: hanya malam-malam terdekat yang dipasang', () {
      final jadwal = [
        for (var malam = 1; malam <= 365; malam++)
          JadwalTugas(
            malamKe: malam,
            tanggal: DateTime(2026, 12, malam),
            anggotaId: 1,
          ),
      ];
      final hasil = daftarPengingat(jadwal, DateTime(2026, 12, 1, 8));

      expect(hasil.length, maksPengingat);
      expect(hasil.keys.first, 1);
      expect(hasil.keys.last, maksPengingat);
    });

    test('Teks bagikan WA berisi malam, tanggal, nama, dan denda', () {
      final teks = teksBagikan(
        malamKe: 1,
        tanggal: DateTime(2026, 12, 11),
        namaPetugas: ['Wayan', 'Made'],
      );

      expect(teks, contains('Malam ke-1'));
      expect(teks, contains('Jumat, 11 Des 2026'));
      expect(teks, contains('1. Wayan\n2. Made'));
      expect(teks, contains(formatRupiah(RondaConfig.dendaTidakHadir)));
    });
  });

  test('formatRupiah memakai titik ribuan', () {
    expect(formatRupiah(0), 'Rp0');
    expect(formatRupiah(50000), 'Rp50.000');
    expect(formatRupiah(1250000), 'Rp1.250.000');
  });

  group('Jam pengingat bisa diubah pengurus', () {
    test('Format, simpan, dan baca jam pengingat', () {
      const j = JamPengingat(7, 5);
      expect(j.label, '07.05');
      expect(JamPengingat.baca(j.simpan()), j);
      expect(JamPengingat.bawaan.label, '17.00');
    });

    test('Nilai tersimpan yang kosong atau rusak kembali ke 17.00', () {
      for (final rusak in [null, '', 'abc', '25:00', '7:61', '7']) {
        expect(JamPengingat.baca(rusak), JamPengingat.bawaan, reason: '$rusak');
      }
    });

    test('Pengingat dipasang sesuai jam pilihan', () {
      final jadwal = [
        for (var malam = 1; malam <= 2; malam++)
          JadwalTugas(
            malamKe: malam,
            tanggal: DateTime(2026, 12, 10 + malam), // 11, 12 Des
            anggotaId: 1,
          ),
      ];
      // 11 Des pukul 18.00: jam 17.00 sudah lewat, tapi 19.30 belum.
      final hasil = daftarPengingat(
        jadwal,
        DateTime(2026, 12, 11, 18),
        jam: const JamPengingat(19, 30),
      );
      expect(hasil.keys, [1, 2]);
      expect(hasil[1], DateTime(2026, 12, 11, 19, 30));
    });
  });
}

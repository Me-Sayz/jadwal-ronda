import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jadwal_ronda/main.dart';
import 'package:jadwal_ronda/services/ronda_provider.dart';

import 'fake_database.dart';

void main() {
  testWidgets(
    'Tambah anggota: form kosong ditolak, lalu data tampil di daftar',
    (tester) async {
      final provider = RondaProvider(FakeDatabaseService());
      await provider.muat();
      await tester.pumpWidget(JadwalRondaApp(provider: provider));

      // Dashboard dalam keadaan kosong.
      expect(find.text('Belum ada anggota'), findsOneWidget);

      // Buka layar Data Anggota -> tampilan kosong.
      await tester.tap(find.text('Data Anggota'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada anggota'), findsOneWidget);

      // Buka form, langsung simpan tanpa isi -> pesan validasi muncul.
      await tester.tap(find.byKey(const Key('tambahAnggota')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('simpanAnggota')));
      await tester.pump();
      expect(find.text('Nama wajib diisi.'), findsOneWidget);
      expect(find.text('No HP wajib diisi.'), findsOneWidget);

      // No HP salah format juga ditolak.
      await tester.enterText(
        find.byKey(const Key('namaField')),
        'Wayan Sudirta',
      );
      await tester.enterText(find.byKey(const Key('noHpField')), '12345');
      await tester.tap(find.byKey(const Key('simpanAnggota')));
      await tester.pump();
      expect(find.textContaining('diawali 08'), findsOneWidget);

      // Isi benar -> kembali ke daftar dan anggota tampil.
      await tester.enterText(
        find.byKey(const Key('noHpField')),
        '081234567890',
      );
      await tester.tap(find.byKey(const Key('simpanAnggota')));
      await tester.pumpAndSettle();

      expect(find.text('Wayan Sudirta'), findsOneWidget);
      expect(find.text('Butuh 7 anggota aktif lagi'), findsOneWidget);
      expect(provider.anggota.single.urutan, 1);
    },
  );

  testWidgets('Menu Jam Pengingat membuka pemilih jam 24 jam', (tester) async {
    final provider = RondaProvider(FakeDatabaseService());
    await provider.muat();
    await tester.pumpWidget(JadwalRondaApp(provider: provider));

    await tester.scrollUntilVisible(find.text('Jam Pengingat'), 200);
    expect(find.textContaining('pukul 17.00'), findsOneWidget);
    await tester.tap(find.text('Jam Pengingat'));
    await tester.pumpAndSettle();
    expect(find.text('Jam pengingat di hari ronda'), findsOneWidget);
  });
}

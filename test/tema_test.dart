import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jadwal_ronda/main.dart';
import 'package:jadwal_ronda/services/ronda_provider.dart';
import 'package:jadwal_ronda/tema/tema_controller.dart';
import 'package:jadwal_ronda/tema/tema_papan.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_database.dart';

void main() {
  test('Belum pernah memilih: ikuti sistem', () async {
    SharedPreferences.setMockInitialValues({});
    final tema = await TemaController.muat();
    expect(tema.mode, ThemeMode.system);
  });

  test('Pilihan tema disimpan dan terbaca lagi saat app dibuka', () async {
    SharedPreferences.setMockInitialValues({});
    final tema = await TemaController.muat();
    await tema.ubah(ThemeMode.dark);

    final dibukaLagi = await TemaController.muat();
    expect(dibukaLagi.mode, ThemeMode.dark);
  });

  test('Nilai tersimpan yang rusak dianggap ikuti sistem', () async {
    SharedPreferences.setMockInitialValues({TemaController.kunci: 'ungu'});
    expect((await TemaController.muat()).mode, ThemeMode.system);
  });

  test('Tema terang dan gelap punya warna status sendiri', () {
    final terang = TemaPapan.terang();
    final gelap = TemaPapan.gelap();
    expect(terang.brightness, Brightness.light);
    expect(gelap.brightness, Brightness.dark);
    expect(
      terang.extension<WarnaPapan>()!.hadir,
      isNot(gelap.extension<WarnaPapan>()!.hadir),
    );
  });

  test(
    'Balik tema: dari tampilan terang jadi gelap, lalu terang lagi',
    () async {
      final tema = TemaController();
      await tema.balik(Brightness.light);
      expect(tema.mode, ThemeMode.dark);
      await tema.balik(Brightness.dark);
      expect(tema.mode, ThemeMode.light);
    },
  );

  testWidgets('Sekali ketuk tombol tema langsung ganti terang/gelap', (
    tester,
  ) async {
    final provider = RondaProvider(FakeDatabaseService());
    await provider.muat();
    final tema = TemaController(ThemeMode.light);
    await tester.pumpWidget(JadwalRondaApp(provider: provider, tema: tema));

    BuildContext ctx() => tester.element(find.text('Menu'));
    expect(Theme.of(ctx()).brightness, Brightness.light);

    await tester.tap(find.byTooltip('Ganti ke tema gelap'));
    await tester.pumpAndSettle();
    expect(tema.mode, ThemeMode.dark);
    expect(Theme.of(ctx()).brightness, Brightness.dark);

    await tester.tap(find.byTooltip('Ganti ke tema terang'));
    await tester.pumpAndSettle();
    expect(Theme.of(ctx()).brightness, Brightness.light);
  });
}

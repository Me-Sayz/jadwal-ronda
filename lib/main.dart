import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/dashboard_screen.dart';
import 'screens/detail_malam_screen.dart';
import 'services/database_service.dart';
import 'services/notifikasi_service.dart';
import 'services/pesan_ronda.dart';
import 'services/ronda_provider.dart';
import 'tema/tema_controller.dart';
import 'tema/tema_papan.dart';

/// Kunci Navigator global, supaya notifikasi (yang tidak punya
/// BuildContext) tetap bisa membuka layar Detail Malam.
final navigatorKey = GlobalKey<NavigatorState>();

void _bukaMalam(int malamKe) => navigatorKey.currentState?.push(
  MaterialPageRoute(builder: (_) => DetailMalamScreen(malamKe: malamKe)),
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final notifikasi = NotifikasiService(onBukaMalam: _bukaMalam);
  await notifikasi.init();

  // Jam pengingat pilihan pengurus (bawaan 17.00), disimpan di HP.
  final prefs = await SharedPreferences.getInstance();
  const kunciJam = 'jam_pengingat';
  final provider = RondaProvider(
    DatabaseService(),
    notifikasi: notifikasi,
    jamPengingat: JamPengingat.baca(prefs.getString(kunciJam)),
    simpanJamPengingat: (j) async => prefs.setString(kunciJam, j.simpan()),
  )..muat();
  // Pilihan tema dibaca sebelum runApp supaya layar pertama sudah benar.
  final tema = await TemaController.muat();
  runApp(
    JadwalRondaApp(provider: provider, tema: tema, navigatorKey: navigatorKey),
  );

  // Minta izin notifikasi setelah tampilan app muncul.
  await notifikasi.mintaIzin();

  // App dibuka dengan mengetuk notifikasi saat app tertutup.
  final malam = await notifikasi.malamDariPeluncuran();
  if (malam != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _bukaMalam(malam));
  }
}

class JadwalRondaApp extends StatelessWidget {
  JadwalRondaApp({
    super.key,
    required this.provider,
    TemaController? tema,
    this.navigatorKey,
  }) : tema = tema ?? TemaController();

  /// Dikirim dari luar supaya test bisa memakai database palsu.
  final RondaProvider provider;

  /// Pilihan terang/gelap. Di test cukup TemaController() tanpa simpan.
  final TemaController tema;
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  Widget build(BuildContext context) {
    // Provider dipasang di atas MaterialApp, jadi SEMUA layar (termasuk
    // yang dibuka lewat Navigator.push) bisa membacanya.
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: provider),
        ChangeNotifierProvider.value(value: tema),
      ],
      // ListenableBuilder: MaterialApp dibangun ulang saat tema diganti.
      child: ListenableBuilder(
        listenable: tema,
        builder: (context, _) => MaterialApp(
          navigatorKey: navigatorKey,
          title: 'Jadwal Ronda',
          debugShowCheckedModeBanner: false,
          theme: TemaPapan.terang(),
          darkTheme: TemaPapan.gelap(),
          themeMode: tema.mode,
          home: const DashboardScreen(),
        ),
      ),
    );
  }
}

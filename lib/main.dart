import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/dashboard_screen.dart';
import 'screens/detail_malam_screen.dart';
import 'services/database_service.dart';
import 'services/notifikasi_service.dart';
import 'services/ronda_provider.dart';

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

  final provider = RondaProvider(DatabaseService(), notifikasi: notifikasi)
    ..muat();
  runApp(JadwalRondaApp(provider: provider, navigatorKey: navigatorKey));

  // Minta izin notifikasi setelah tampilan app muncul.
  await notifikasi.mintaIzin();

  // App dibuka dengan mengetuk notifikasi saat app tertutup.
  final malam = await notifikasi.malamDariPeluncuran();
  if (malam != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _bukaMalam(malam));
  }
}

class JadwalRondaApp extends StatelessWidget {
  const JadwalRondaApp({super.key, required this.provider, this.navigatorKey});

  /// Dikirim dari luar supaya test bisa memakai database palsu.
  final RondaProvider provider;
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  Widget build(BuildContext context) {
    // Provider dipasang di atas MaterialApp, jadi SEMUA layar (termasuk
    // yang dibuka lewat Navigator.push) bisa membacanya.
    return ChangeNotifierProvider.value(
      value: provider,
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'Jadwal Ronda',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF283593)),
          cardTheme: const CardThemeData(margin: EdgeInsets.zero),
          inputDecorationTheme: const InputDecorationTheme(
            border: OutlineInputBorder(),
          ),
        ),
        home: const DashboardScreen(),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pilihan tema: ikuti sistem, terang, atau gelap.
/// Pilihan disimpan di SharedPreferences (penyimpanan kecil kunci-nilai di
/// HP), jadi tetap sama saat aplikasi dibuka lagi. Tidak masuk database
/// sqflite karena ini pengaturan tampilan, bukan data ronda.
class TemaController extends ChangeNotifier {
  TemaController([this._mode = ThemeMode.system, this._simpan]);

  static const kunci = 'mode_tema';

  ThemeMode _mode;
  final Future<void> Function(ThemeMode mode)? _simpan;

  ThemeMode get mode => _mode;

  /// Membaca pilihan terakhir. Kalau belum pernah memilih, ikuti sistem.
  static Future<TemaController> muat() async {
    final prefs = await SharedPreferences.getInstance();
    final tersimpan = prefs.getString(kunci);
    final mode = ThemeMode.values.firstWhere(
      (m) => m.name == tersimpan,
      orElse: () => ThemeMode.system,
    );
    return TemaController(mode, (m) async => prefs.setString(kunci, m.name));
  }

  Future<void> ubah(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners(); // tampilan langsung berganti, simpan menyusul
    await _simpan?.call(mode);
  }

  static String label(ThemeMode m) => switch (m) {
    ThemeMode.system => 'Ikuti sistem',
    ThemeMode.light => 'Terang (papan kayu)',
    ThemeMode.dark => 'Gelap (papan kapur)',
  };

  static IconData ikon(ThemeMode m) => switch (m) {
    ThemeMode.system => Icons.brightness_auto,
    ThemeMode.light => Icons.light_mode,
    ThemeMode.dark => Icons.dark_mode,
  };
}

/// Tombol di AppBar untuk memilih tema.
class TombolTema extends StatelessWidget {
  const TombolTema({super.key, required this.controller});

  final TemaController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => PopupMenuButton<ThemeMode>(
      tooltip: 'Tema tampilan',
      icon: Icon(TemaController.ikon(controller.mode)),
      initialValue: controller.mode,
      onSelected: controller.ubah,
      itemBuilder: (_) => [
        for (final m in ThemeMode.values)
          CheckedPopupMenuItem(
            value: m,
            checked: m == controller.mode,
            child: Text(TemaController.label(m)),
          ),
      ],
    ),
  );
}

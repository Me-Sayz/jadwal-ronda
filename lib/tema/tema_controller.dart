import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tema terang/gelap. Sebelum pengguna menekan tombol, tema mengikuti
/// pengaturan HP (ThemeMode.system).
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

  /// Sekali ketuk: kalau sekarang tampil gelap jadi terang, dan sebaliknya.
  /// [tampilSekarang] adalah kecerahan yang sedang terlihat di layar, supaya
  /// saat masih "ikuti sistem" ketukan pertama juga langsung berganti.
  Future<void> balik(Brightness tampilSekarang) => ubah(
    tampilSekarang == Brightness.dark ? ThemeMode.light : ThemeMode.dark,
  );
}

/// Tombol di AppBar: sekali ketuk langsung ganti terang/gelap.
/// Ikonnya menunjukkan tema tujuan: bulan saat terang, matahari saat gelap.
class TombolTema extends StatelessWidget {
  const TombolTema({super.key, required this.controller});

  final TemaController controller;

  @override
  Widget build(BuildContext context) {
    final gelap = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: gelap ? 'Ganti ke tema terang' : 'Ganti ke tema gelap',
      icon: Icon(gelap ? Icons.light_mode : Icons.dark_mode),
      onPressed: () => controller.balik(Theme.of(context).brightness),
    );
  }
}

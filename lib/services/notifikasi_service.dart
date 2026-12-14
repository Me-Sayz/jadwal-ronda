import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'pesan_ronda.dart';

/// BONUS: notifikasi pengingat sore hari di HP pengurus.
///
/// Notifikasinya dijadwalkan oleh HP itu sendiri (notifikasi lokal),
/// jadi tidak butuh internet atau server. Kalau HP direstart, plugin
/// otomatis menjadwalkan ulang (lihat receiver di AndroidManifest.xml).
class NotifikasiService {
  NotifikasiService({required this.onBukaMalam});

  /// Dipanggil saat notifikasi diketuk, dengan nomor malamnya.
  final void Function(int malamKe) onBukaMalam;

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _siap = false;

  /// BigTextStyle supaya daftar nama yang panjang tidak terpotong.
  NotificationDetails _detail(String isi) => NotificationDetails(
    android: AndroidNotificationDetails(
      'pengingat_ronda', // id channel
      'Pengingat ronda', // nama channel di pengaturan HP
      channelDescription: 'Pengingat sore hari sebelum jadwal ronda',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(isi),
    ),
  );

  /// Siapkan zona waktu + plugin.
  /// Kalau gagal, aplikasi tetap jalan, hanya tanpa notifikasi.
  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      final zona = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zona.identifier));

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (respon) {
          final malam = int.tryParse(respon.payload ?? '');
          if (malam != null) onBukaMalam(malam);
        },
      );
      _siap = true;
    } catch (e) {
      debugPrint('Notifikasi tidak aktif: $e');
    }
  }

  /// Minta izin notifikasi (Android 13 ke atas menampilkan dialog).
  /// Dipanggil SETELAH tampilan app muncul.
  Future<void> mintaIzin() async {
    if (!_siap) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  /// Kalau aplikasi dibuka DARI notifikasi (saat app tertutup),
  /// kembalikan nomor malamnya.
  Future<int?> malamDariPeluncuran() async {
    if (!_siap) return null;
    final detail = await _plugin.getNotificationAppLaunchDetails();
    if (detail?.didNotificationLaunchApp != true) return null;
    return int.tryParse(detail!.notificationResponse?.payload ?? '');
  }

  /// Hapus semua pengingat lama, lalu jadwalkan ulang sesuai jadwal terbaru.
  /// [pengingat] berasal dari daftarPengingat() di pesan_ronda.dart.
  Future<void> jadwalkanUlang(
    Map<int, DateTime> pengingat,
    List<String> Function(int malamKe) namaPetugas,
  ) async {
    if (!_siap) return;
    await _plugin.cancelAllPendingNotifications();
    for (final e in pengingat.entries) {
      await _plugin.zonedSchedule(
        id: e.key, // id = nomor malam, jadi tidak bentrok
        scheduledDate: tz.TZDateTime.from(e.value, tz.local),
        notificationDetails: _detail(teksPengingat(namaPetugas(e.key))),
        // "inexact" tidak butuh izin alarm tepat waktu; bisa meleset
        // beberapa menit, tapi untuk pengingat sore itu cukup.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: 'Ronda malam ini (malam ke-${e.key})',
        body: teksPengingat(namaPetugas(e.key)),
        payload: '${e.key}',
      );
    }
  }

  /// Untuk demo: tampilkan pengingat malam itu SEKARANG, tanpa menunggu
  /// jam pengingat.
  Future<bool> tampilkanSekarang(int malamKe, List<String> namaPetugas) async {
    if (!_siap) return false;
    await _plugin.show(
      id: malamKe,
      title: 'Ronda malam ini (malam ke-$malamKe)',
      body: teksPengingat(namaPetugas),
      notificationDetails: _detail(teksPengingat(namaPetugas)),
      payload: '$malamKe',
    );
    return true;
  }
}

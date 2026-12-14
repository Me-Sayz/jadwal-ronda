import 'package:flutter/material.dart';

import '../models/jadwal_tugas.dart';
import '../models/permintaan_tukar.dart';
import '../tema/tema_papan.dart';

/// Label kecil berwarna untuk status kehadiran.
class StatusKehadiranChip extends StatelessWidget {
  const StatusKehadiranChip(this.status, {super.key});

  final StatusKehadiran status;

  /// Warna status mengikuti tema (lebih terang di tema gelap).
  static Color warna(BuildContext context, StatusKehadiran s) {
    final w = WarnaPapan.of(context);
    return switch (s) {
      StatusKehadiran.belumDicatat => w.belum,
      StatusKehadiran.hadir => w.hadir,
      StatusKehadiran.digantikan => w.digantikan,
      StatusKehadiran.tidakHadir => w.tidakHadir,
    };
  }

  static IconData ikon(StatusKehadiran s) => switch (s) {
    StatusKehadiran.belumDicatat => Icons.schedule,
    StatusKehadiran.hadir => Icons.check_circle,
    StatusKehadiran.digantikan => Icons.swap_horiz,
    StatusKehadiran.tidakHadir => Icons.cancel,
  };

  @override
  Widget build(BuildContext context) => _Label(
    teks: status.label,
    warna: warna(context, status),
    ikon: ikon(status),
  );
}

/// Label kecil berwarna untuk status permintaan tukar.
class StatusTukarChip extends StatelessWidget {
  const StatusTukarChip(this.status, {super.key});

  final StatusTukar status;

  @override
  Widget build(BuildContext context) => switch (status) {
    StatusTukar.menunggu => _Label(
      teks: status.label,
      warna: WarnaPapan.of(context).menunggu,
      ikon: Icons.hourglass_top,
    ),
    StatusTukar.disetujui => _Label(
      teks: status.label,
      warna: WarnaPapan.of(context).hadir,
      ikon: Icons.check_circle,
    ),
    StatusTukar.ditolak => _Label(
      teks: status.label,
      warna: WarnaPapan.of(context).tidakHadir,
      ikon: Icons.block,
    ),
  };
}

class _Label extends StatelessWidget {
  const _Label({required this.teks, required this.warna, required this.ikon});

  final String teks;
  final Color warna;
  final IconData ikon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: warna.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: warna.withValues(alpha: 0.6)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(ikon, size: 14, color: warna),
        const SizedBox(width: 4),
        Text(
          teks,
          style: TextStyle(
            color: warna,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

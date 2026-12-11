import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/jadwal_tugas.dart';
import '../services/ronda_config.dart';
import '../services/ronda_provider.dart';
import '../services/format.dart';
import '../widgets/state_view.dart';

/// Rekap denda per anggota, terbesar di atas.
class RekapDendaScreen extends StatelessWidget {
  const RekapDendaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RondaProvider>();
    final tema = Theme.of(context);
    final rekap = p.rekapDenda.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    int jumlahAbsen(int anggotaId) => p.jadwal
        .where(
          (t) =>
              t.anggotaId == anggotaId &&
              t.status == StatusKehadiran.tidakHadir,
        )
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Rekap Denda')),
      body: StateView(
        isLoading: p.isLoading,
        error: p.error,
        onRetry: p.muat,
        isEmpty: rekap.isEmpty,
        empty: EmptyView(
          ikon: Icons.celebration_outlined,
          judul: 'Belum ada denda',
          pesan:
              'Denda ${formatRupiah(RondaConfig.dendaTidakHadir)} dikenakan '
              'kalau anggota tidak hadir tanpa pengganti.',
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: tema.colorScheme.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.payments),
                title: const Text('Total denda'),
                trailing: Text(
                  formatRupiah(p.totalDenda),
                  style: tema.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tidak hadir tanpa pengganti: '
              '${formatRupiah(RondaConfig.dendaTidakHadir)} per malam. '
              'Yang digantikan tidak didenda.',
              style: tema.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            for (final e in rekap)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text('${p.anggotaById(e.key)?.urutan ?? '-'}'),
                    ),
                    title: Text(p.namaAnggota(e.key)),
                    subtitle: Text('${jumlahAbsen(e.key)}x tidak hadir'),
                    trailing: Text(
                      formatRupiah(e.value),
                      style: tema.textTheme.titleMedium,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

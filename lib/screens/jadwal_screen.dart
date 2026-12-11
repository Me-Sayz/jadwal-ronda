import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/jadwal_tugas.dart';
import '../services/ronda_provider.dart';
import '../services/format.dart';
import '../widgets/state_view.dart';
import 'buat_jadwal_screen.dart';
import 'detail_malam_screen.dart';

/// Daftar semua malam di jadwal. Ketuk satu malam untuk catat kehadiran.
class JadwalScreen extends StatelessWidget {
  const JadwalScreen({super.key});

  void _buatJadwal(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const BuatJadwalScreen()),
  );

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RondaProvider>();
    final sekarang = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Ronda'),
        actions: [
          if (p.jadwal.isNotEmpty)
            IconButton(
              tooltip: 'Buat jadwal baru',
              icon: const Icon(Icons.autorenew),
              onPressed: () => _buatJadwal(context),
            ),
        ],
      ),
      body: StateView(
        isLoading: p.isLoading,
        error: p.error,
        onRetry: p.muat,
        isEmpty: p.jadwal.isEmpty,
        empty: EmptyView(
          ikon: Icons.calendar_month_outlined,
          judul: 'Belum ada jadwal',
          pesan: 'Jadwal dibuat otomatis bergilir sesuai nomor urut anggota.',
          aksi: FilledButton.icon(
            onPressed: () => _buatJadwal(context),
            icon: const Icon(Icons.add),
            label: const Text('Buat jadwal'),
          ),
        ),
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: p.daftarMalam.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final malam = p.daftarMalam[i];
            final tugas = p.tugasMalam(malam);
            final tanggal = tugas.first.tanggal;
            final dicatat = tugas
                .where((t) => t.status != StatusKehadiran.belumDicatat)
                .length;
            final hariIni = hariSama(tanggal, sekarang);

            return Card(
              color: hariIni
                  ? Theme.of(context).colorScheme.primaryContainer
                  : null,
              child: ListTile(
                leading: CircleAvatar(child: Text('$malam')),
                title: Text(
                  formatTanggalPanjang(tanggal) +
                      (hariIni ? ' · Malam ini' : ''),
                ),
                subtitle: Text(
                  tugas.map((t) => p.namaAnggota(t.anggotaId)).join(', '),
                ),
                trailing: Text(
                  '$dicatat/${tugas.length}\ndicatat',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DetailMalamScreen(malamKe: malam),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

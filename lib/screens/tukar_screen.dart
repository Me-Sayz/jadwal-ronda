import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/permintaan_tukar.dart';
import '../services/ronda_provider.dart';
import '../widgets/aksi.dart';
import '../services/format.dart';
import '../tema/tema_papan.dart';
import '../widgets/state_view.dart';
import '../widgets/status_chip.dart';
import 'tukar_form_screen.dart';

/// Daftar permintaan tukar jadwal + tombol persetujuan kedua pihak.
class TukarScreen extends StatelessWidget {
  const TukarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RondaProvider>();
    final adaJadwal = p.jadwal.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Tukar Jadwal')),
      floatingActionButton: adaJadwal
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TukarFormScreen()),
              ),
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Ajukan tukar'),
            )
          : null,
      body: StateView(
        isLoading: p.isLoading,
        error: p.error,
        onRetry: p.muat,
        isEmpty: p.permintaan.isEmpty,
        empty: EmptyView(
          ikon: Icons.swap_horiz,
          judul: 'Belum ada permintaan tukar',
          pesan: adaJadwal
              ? 'Tukar jadwal harus disetujui kedua anggota dan tidak boleh '
                    'membuat siapa pun bertugas dua malam berturut-turut.'
              : 'Buat jadwal dulu sebelum mengajukan tukar.',
        ),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: p.permintaan.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) => _KartuTukar(p.permintaan[i]),
        ),
      ),
    );
  }
}

class _KartuTukar extends StatelessWidget {
  const _KartuTukar(this.pt);

  final PermintaanTukar pt;

  @override
  Widget build(BuildContext context) {
    final p = context.read<RondaProvider>();
    final menunggu = pt.status == StatusTukar.menunggu;

    String slot(int id, int malam) {
      final t = p.tanggalMalam(malam);
      return '${p.namaAnggota(id)}\nMalam ke-$malam'
          '${t == null ? '' : ' (${formatTanggalPendek(t)})'}';
    }

    Widget persetujuan(String label, bool setuju, VoidCallback onSetuju) => Row(
      children: [
        Icon(
          setuju ? Icons.check_box : Icons.check_box_outline_blank,
          color: setuju ? WarnaPapan.of(context).hadir : null,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(label)),
        if (menunggu && !setuju)
          TextButton(onPressed: onSetuju, child: const Text('Setujui')),
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(slot(pt.pemohonId, pt.malamPemohon))),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.swap_horiz),
                ),
                Expanded(
                  child: Text(
                    slot(pt.targetId, pt.malamTarget),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            persetujuan(
              'Pemohon (${p.namaAnggota(pt.pemohonId)}) setuju',
              pt.setujuPemohon,
              () => jalankanAksi(
                context,
                () => p.setujuiTukar(pt, pemohon: true),
              ),
            ),
            persetujuan(
              'Target (${p.namaAnggota(pt.targetId)}) setuju',
              pt.setujuTarget,
              () => jalankanAksi(
                context,
                () => p.setujuiTukar(pt, target: true),
                pesanSukses: 'Persetujuan dicatat.',
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                StatusTukarChip(pt.status),
                const Spacer(),
                if (menunggu)
                  TextButton.icon(
                    onPressed: () => jalankanAksi(
                      context,
                      () => p.tolakTukar(pt),
                      pesanSukses: 'Permintaan ditolak.',
                    ),
                    icon: const Icon(Icons.block),
                    label: const Text('Tolak'),
                  )
                else
                  IconButton(
                    tooltip: 'Hapus dari daftar',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () =>
                        jalankanAksi(context, () => p.hapusPermintaan(pt)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

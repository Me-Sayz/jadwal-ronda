import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/jadwal_tugas.dart';
import '../services/format.dart';
import '../services/ronda_config.dart';
import '../services/ronda_provider.dart';
import '../widgets/aksi.dart';
import '../tema/tema_papan.dart';
import '../widgets/state_view.dart';

/// Rekap denda per anggota. Yang masih punya sisa denda di atas.
/// Buka satu anggota untuk menandai dendanya lunas per malam.
class RekapDendaScreen extends StatelessWidget {
  const RekapDendaScreen({super.key});

  Future<void> _ubahLunas(
    BuildContext context,
    JadwalTugas tugas, {
    required bool lunas,
  }) async {
    final p = context.read<RondaProvider>();
    final nama = p.namaAnggota(tugas.anggotaId);
    if (!lunas) {
      final yakin = await konfirmasi(
        context,
        judul: 'Batalkan tanda lunas?',
        pesan:
            'Denda $nama malam ke-${tugas.malamKe} akan dihitung belum '
            'dibayar lagi.',
        tombolYa: 'Batalkan lunas',
      );
      if (!yakin || !context.mounted) return;
    }
    await jalankanAksi(
      context,
      () => p.tandaiLunas(tugas, lunas: lunas),
      pesanSukses: lunas
          ? 'Denda $nama malam ke-${tugas.malamKe} lunas.'
          : 'Tanda lunas dibatalkan.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RondaProvider>();
    final tema = Theme.of(context);
    final total = p.rekapDenda;
    final sisa = p.rekapSisaDenda;
    final anggotaIds = total.keys.toList()
      ..sort((a, b) {
        final beda = (sisa[b] ?? 0).compareTo(sisa[a] ?? 0);
        return beda != 0 ? beda : total[b]!.compareTo(total[a]!);
      });

    return Scaffold(
      appBar: AppBar(title: const Text('Rekap Denda')),
      body: StateView(
        isLoading: p.isLoading,
        error: p.error,
        onRetry: p.muat,
        isEmpty: anggotaIds.isEmpty,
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
            _Ringkasan(total: p.totalDenda, sisa: p.totalSisaDenda),
            const SizedBox(height: 8),
            Text(
              'Tidak hadir tanpa pengganti: '
              '${formatRupiah(RondaConfig.dendaTidakHadir)} per malam. '
              'Yang digantikan tidak didenda. Ketuk nama untuk mencatat '
              'pembayaran.',
              style: tema.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            for (final id in anggotaIds)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: ExpansionTile(
                    shape: const Border(),
                    leading: CircleAvatar(
                      child: Text('${p.anggotaById(id)?.urutan ?? '-'}'),
                    ),
                    title: Text(p.namaAnggota(id)),
                    subtitle: Text(
                      '${p.dendaAnggota(id).length}x tidak hadir · '
                      '${(sisa[id] ?? 0) == 0 ? 'Lunas' : 'Sisa ${formatRupiah(sisa[id]!)}'}',
                      style: TextStyle(
                        color: (sisa[id] ?? 0) == 0
                            ? WarnaPapan.of(context).hadir
                            : tema.colorScheme.error,
                      ),
                    ),
                    trailing: Text(
                      formatRupiah(total[id]!),
                      style: tema.textTheme.titleMedium,
                    ),
                    children: [
                      for (final t in p.dendaAnggota(id))
                        ListTile(
                          dense: true,
                          title: Text(
                            'Malam ke-${t.malamKe} · '
                            '${formatTanggalPendek(t.tanggal)}',
                          ),
                          subtitle: Text(
                            t.dendaLunas
                                ? 'Lunas'
                                : 'Belum dibayar '
                                      '${formatRupiah(p.service.dendaUntuk(t))}',
                          ),
                          trailing: t.dendaLunas
                              ? TextButton(
                                  onPressed: () =>
                                      _ubahLunas(context, t, lunas: false),
                                  child: const Text('Batalkan'),
                                )
                              : FilledButton.tonal(
                                  onPressed: () =>
                                      _ubahLunas(context, t, lunas: true),
                                  child: const Text('Tandai lunas'),
                                ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Kartu ringkasan: total, sudah dibayar, dan sisa.
class _Ringkasan extends StatelessWidget {
  const _Ringkasan({required this.total, required this.sisa});

  final int total;
  final int sisa;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    Widget baris(String label, int nilai, {bool tebal = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            formatRupiah(nilai),
            style:
                (tebal ? tema.textTheme.titleLarge : tema.textTheme.bodyLarge)
                    ?.copyWith(fontWeight: tebal ? FontWeight.bold : null),
          ),
        ],
      ),
    );

    return Card(
      color: sisa == 0
          ? tema.colorScheme.secondaryContainer
          : tema.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            baris('Total denda', total),
            baris('Sudah dibayar', total - sisa),
            const Divider(),
            baris('Belum dibayar', sisa, tebal: true),
          ],
        ),
      ),
    );
  }
}

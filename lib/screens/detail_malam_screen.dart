import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/anggota.dart';
import '../models/jadwal_tugas.dart';
import '../services/format.dart';
import '../services/pesan_ronda.dart';
import '../services/ronda_config.dart';
import '../services/ronda_provider.dart';
import '../widgets/aksi.dart';
import '../widgets/state_view.dart';
import '../widgets/status_chip.dart';

/// Detail satu malam: siapa yang bertugas dan catat kehadirannya.
class DetailMalamScreen extends StatelessWidget {
  const DetailMalamScreen({super.key, required this.malamKe});

  final int malamKe;

  /// Bagikan jadwal malam ini lewat menu share Android (pilih WhatsApp).
  Future<void> _bagikan(BuildContext context) async {
    final p = context.read<RondaProvider>();
    final teks = teksBagikan(
      malamKe: malamKe,
      tanggal: p.tanggalMalam(malamKe)!,
      namaPetugas: p.namaPetugasMalam(malamKe),
    );
    await SharePlus.instance.share(ShareParams(text: teks));
  }

  /// Untuk demo: munculkan notifikasi pengingat sekarang juga.
  Future<void> _cobaPengingat(BuildContext context) async {
    final p = context.read<RondaProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final berhasil =
        await p.notifikasi?.tampilkanSekarang(
          malamKe,
          p.namaPetugasMalam(malamKe),
        ) ??
        false;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          berhasil
              ? 'Notifikasi dikirim. Aslinya muncul otomatis pukul '
                    '${RondaConfig.jamPengingat}.00 di hari ronda.'
              : 'Notifikasi tidak aktif. Cek izin notifikasi aplikasi.',
        ),
      ),
    );
  }

  /// Bottom sheet untuk memilih status kehadiran.
  Future<void> _ubahStatus(BuildContext context, JadwalTugas tugas) async {
    final provider = context.read<RondaProvider>();
    final status = await showModalBottomSheet<StatusKehadiran>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Kehadiran ${provider.namaAnggota(tugas.anggotaId)}',
              style: Theme.of(ctx).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final s in StatusKehadiran.values)
              ListTile(
                leading: Icon(
                  StatusKehadiranChip.ikon(s),
                  color: StatusKehadiranChip.warna(s),
                ),
                title: Text(s.label),
                subtitle: switch (s) {
                  StatusKehadiran.digantikan => const Text(
                    'Pilih pengganti, tidak didenda',
                  ),
                  StatusKehadiran.tidakHadir => const Text(
                    'Tanpa pengganti, kena denda',
                  ),
                  _ => null,
                },
                selected: s == tugas.status,
                onTap: () => Navigator.pop(ctx, s),
              ),
          ],
        ),
      ),
    );
    if (status == null || !context.mounted) return;

    int? penggantiId;
    if (status == StatusKehadiran.digantikan) {
      penggantiId = await _pilihPengganti(context, tugas);
      if (penggantiId == null || !context.mounted) return;
    }

    await jalankanAksi(
      context,
      () => provider.catatKehadiran(tugas, status, penggantiId: penggantiId),
    );
  }

  /// Pengganti: anggota aktif yang malam ini tidak sedang bertugas.
  Future<int?> _pilihPengganti(BuildContext context, JadwalTugas tugas) {
    final p = context.read<RondaProvider>();
    final sibuk = <int>{};
    for (final t in p.tugasMalam(malamKe)) {
      sibuk.add(t.anggotaId);
      if (t.penggantiId != null) sibuk.add(t.penggantiId!);
    }
    final calon = p.anggotaAktif.where((a) => !sibuk.contains(a.id)).toList();

    return showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Pilih pengganti'),
        children: [
          if (calon.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Tidak ada anggota lain yang tersedia.'),
            ),
          for (final Anggota a in calon)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, a.id),
              child: Text('${a.urutan}. ${a.nama}'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RondaProvider>();
    final tugas = p.tugasMalam(malamKe);
    final tanggal = p.tanggalMalam(malamKe);
    final dendaMalam = tugas.fold(
      0,
      (total, t) => total + p.service.dendaUntuk(t),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('Malam ke-$malamKe'),
        actions: [
          if (tugas.isNotEmpty) ...[
            IconButton(
              tooltip: 'Coba pengingat sekarang',
              icon: const Icon(Icons.notifications_active_outlined),
              onPressed: () => _cobaPengingat(context),
            ),
            IconButton(
              tooltip: 'Bagikan ke WA',
              icon: const Icon(Icons.share),
              onPressed: () => _bagikan(context),
            ),
          ],
        ],
      ),
      body: StateView(
        isLoading: p.isLoading,
        error: p.error,
        onRetry: p.muat,
        isEmpty: tugas.isEmpty,
        empty: const EmptyView(
          ikon: Icons.event_busy,
          judul: 'Malam ini tidak ada di jadwal',
          pesan: 'Jadwal mungkin sudah dibuat ulang.',
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              formatTanggalPanjang(tanggal ?? DateTime.now()),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Ketuk nama untuk mencatat kehadiran. '
              'Denda malam ini: ${formatRupiah(dendaMalam)}',
            ),
            const SizedBox(height: 16),
            for (final t in tugas)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: Icon(
                      StatusKehadiranChip.ikon(t.status),
                      color: StatusKehadiranChip.warna(t.status),
                    ),
                    title: Text(p.namaAnggota(t.anggotaId)),
                    subtitle: t.status == StatusKehadiran.digantikan
                        ? Text(
                            'Digantikan oleh ${p.namaAnggota(t.penggantiId)}',
                          )
                        : Text(p.anggotaById(t.anggotaId)?.noHp ?? ''),
                    trailing: StatusKehadiranChip(t.status),
                    onTap: () => _ubahStatus(context, t),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

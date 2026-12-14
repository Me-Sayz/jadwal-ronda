import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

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
    // Cek dulu sebelum membuka pilihan, supaya pengurus tidak memilih
    // status lalu baru ditolak.
    if (!provider.bisaDicatat(malamKe)) {
      tampilkanPesan(
        context,
        'Malam ini belum tiba. Kehadiran baru bisa dicatat mulai '
        '${formatTanggalPanjang(tugas.tanggal)}.',
        error: true,
      );
      return;
    }
    if (tugas.dendaLunas) {
      tampilkanPesan(
        context,
        'Denda ini sudah lunas. Batalkan tanda lunas di Rekap Denda dulu '
        'kalau kehadirannya mau diubah.',
        error: true,
      );
      return;
    }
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
                  color: StatusKehadiranChip.warna(ctx, s),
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
  /// Yang bertugas malam sebelum/sesudahnya tetap boleh (pengganti
  /// darurat), tapi diberi keterangan dan ditaruh paling bawah.
  Future<int?> _pilihPengganti(BuildContext context, JadwalTugas tugas) {
    final p = context.read<RondaProvider>();
    final sibuk = <int>{};
    for (final t in p.tugasMalam(malamKe)) {
      sibuk.add(t.anggotaId);
      if (t.penggantiId != null) sibuk.add(t.penggantiId!);
    }
    final calon = [
      for (final a in p.anggotaAktif)
        if (!sibuk.contains(a.id))
          (anggota: a, berdekatan: p.malamTugasBerdekatan(malamKe, a.id!)),
    ]..sort((x, y) => x.berdekatan.length.compareTo(y.berdekatan.length));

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
          for (final c in calon)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text('${c.anggota.urutan}. ${c.anggota.nama}'),
              subtitle: c.berdekatan.isEmpty
                  ? null
                  : Text(
                      'Juga bertugas malam ke-${c.berdekatan.join(' & ')} '
                      '(jadi berturut-turut)',
                      style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                    ),
              onTap: () => Navigator.pop(ctx, c.anggota.id),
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
    final bisaDicatat = p.bisaDicatat(malamKe);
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
              bisaDicatat
                  ? 'Ketuk nama untuk mencatat kehadiran. '
                        'Denda malam ini: ${formatRupiah(dendaMalam)}'
                  : 'Malam ini belum tiba. Kehadiran bisa dicatat mulai '
                        'tanggal di atas.',
            ),
            const SizedBox(height: 16),
            for (final t in tugas)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: Icon(
                      StatusKehadiranChip.ikon(t.status),
                      color: StatusKehadiranChip.warna(context, t.status),
                    ),
                    title: Text(p.namaAnggota(t.anggotaId)),
                    subtitle: switch (t) {
                      _ when t.status == StatusKehadiran.digantikan => Text(
                        'Digantikan oleh ${p.namaAnggota(t.penggantiId)}',
                      ),
                      _ when t.dendaLunas => const Text('Denda sudah lunas'),
                      _ => Text(p.anggotaById(t.anggotaId)?.noHp ?? ''),
                    },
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

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/anggota.dart';
import '../services/ronda_config.dart';
import '../services/ronda_provider.dart';
import '../widgets/aksi.dart';
import '../widgets/state_view.dart';
import 'anggota_form_screen.dart';

/// Daftar anggota (urut nomor giliran) + tambah, ubah, hapus.
class AnggotaScreen extends StatelessWidget {
  const AnggotaScreen({super.key});

  void _bukaForm(BuildContext context, [Anggota? anggota]) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => AnggotaFormScreen(anggota: anggota)),
  );

  Future<void> _hapus(BuildContext context, Anggota a) async {
    final yakin = await konfirmasi(
      context,
      judul: 'Hapus anggota?',
      pesan: '${a.nama} akan dihapus permanen.',
      tombolYa: 'Hapus',
    );
    if (!yakin || !context.mounted) return;
    await jalankanAksi(
      context,
      () => context.read<RondaProvider>().hapusAnggota(a),
      pesanSukses: '${a.nama} dihapus.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RondaProvider>();
    final kurang = RondaConfig.minimalAnggotaAktif - p.anggotaAktif.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Data Anggota')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('tambahAnggota'),
        onPressed: () => _bukaForm(context),
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah'),
      ),
      body: StateView(
        isLoading: p.isLoading,
        error: p.error,
        onRetry: p.muat,
        isEmpty: p.anggota.isEmpty,
        empty: EmptyView(
          ikon: Icons.people_outline,
          judul: 'Belum ada anggota',
          pesan:
              'Tambahkan minimal ${RondaConfig.minimalAnggotaAktif} '
              'anggota aktif supaya jadwal bisa dibuat.',
        ),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            if (kurang > 0)
              Card(
                color: Theme.of(context).colorScheme.tertiaryContainer,
                child: ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text('Butuh $kurang anggota aktif lagi'),
                  subtitle: Text(
                    'Jadwal butuh minimal ${RondaConfig.minimalAnggotaAktif} '
                    'anggota aktif agar tidak ada yang bertugas dua malam '
                    'berturut-turut.',
                  ),
                ),
              ),
            for (final a in p.anggota)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${a.urutan}')),
                    title: Text(a.nama),
                    subtitle: Text(a.aktif ? a.noHp : '${a.noHp} · Nonaktif'),
                    enabled: a.aktif,
                    onTap: () => _bukaForm(context, a),
                    trailing: IconButton(
                      tooltip: 'Hapus',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _hapus(context, a),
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

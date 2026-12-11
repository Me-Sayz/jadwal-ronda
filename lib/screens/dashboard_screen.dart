import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/ronda_config.dart';
import '../services/ronda_provider.dart';
import '../services/format.dart';
import '../widgets/state_view.dart';
import 'anggota_screen.dart';
import 'detail_malam_screen.dart';
import 'jadwal_screen.dart';
import 'rekap_denda_screen.dart';
import 'tukar_screen.dart';

/// Layar utama: jadwal malam ini, ringkasan, dan menu ke layar lain.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _buka(BuildContext context, Widget layar) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => layar));

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RondaProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal Ronda & Piket')),
      body: StateView(
        isLoading: p.isLoading,
        error: p.error,
        onRetry: p.muat,
        isEmpty:
            false, // dashboard selalu tampil, kosongnya ditangani per kartu
        empty: const SizedBox(),
        child: RefreshIndicator(
          onRefresh: p.muat,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _KartuMalam(
                onBuka: (m) => _buka(context, DetailMalamScreen(malamKe: m)),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _Ringkasan(
                      ikon: Icons.groups,
                      label: 'Anggota aktif',
                      nilai: '${p.anggotaAktif.length}',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Ringkasan(
                      ikon: Icons.payments,
                      label: 'Denda belum dibayar',
                      nilai: formatRupiah(p.totalSisaDenda),
                      onTap: () => _buka(context, const RekapDendaScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Menu', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              _Menu(
                ikon: Icons.people,
                judul: 'Data Anggota',
                sub: 'Tambah, ubah, dan hapus anggota',
                onTap: () => _buka(context, const AnggotaScreen()),
              ),
              _Menu(
                ikon: Icons.calendar_month,
                judul: 'Jadwal Ronda',
                sub: 'Buat jadwal bergilir dan catat kehadiran',
                onTap: () => _buka(context, const JadwalScreen()),
              ),
              _Menu(
                ikon: Icons.swap_horiz,
                judul: 'Tukar Jadwal',
                sub: p.permintaanMenunggu.isEmpty
                    ? 'Ajukan dan setujui tukar jadwal'
                    : '${p.permintaanMenunggu.length} permintaan menunggu',
                onTap: () => _buka(context, const TukarScreen()),
              ),
              _Menu(
                ikon: Icons.receipt_long,
                judul: 'Rekap Denda',
                sub:
                    'Tidak hadir tanpa pengganti: '
                    '${formatRupiah(RondaConfig.dendaTidakHadir)}',
                onTap: () => _buka(context, const RekapDendaScreen()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu besar berisi jadwal malam ini (atau jadwal berikutnya).
class _KartuMalam extends StatelessWidget {
  const _KartuMalam({required this.onBuka});

  final void Function(int malamKe) onBuka;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RondaProvider>();
    final tema = Theme.of(context);
    final sekarang = DateTime.now();

    if (p.anggota.isEmpty || p.jadwal.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: EmptyView(
            ikon: Icons.nightlight_round,
            judul: p.anggota.isEmpty ? 'Belum ada anggota' : 'Belum ada jadwal',
            pesan: p.anggota.isEmpty
                ? 'Tambahkan minimal ${RondaConfig.minimalAnggotaAktif} '
                      'anggota aktif lewat menu Data Anggota.'
                : 'Buat jadwal bergilir lewat menu Jadwal Ronda.',
          ),
        ),
      );
    }

    final malam = p.malamBerikutnya(sekarang);
    if (malam == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: EmptyView(
            ikon: Icons.event_busy,
            judul: 'Jadwal sudah habis',
            pesan: 'Semua malam di jadwal sudah lewat. Buat jadwal baru.',
          ),
        ),
      );
    }

    final tanggal = p.tanggalMalam(malam)!;
    final malamIni = hariSama(tanggal, sekarang);

    return Card(
      color: tema.colorScheme.primaryContainer,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onBuka(malam),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.nightlight_round),
                  const SizedBox(width: 8),
                  Text(
                    malamIni ? 'Ronda malam ini' : 'Ronda berikutnya',
                    style: tema.textTheme.titleMedium,
                  ),
                  const Spacer(),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 4),
              Text('Malam ke-$malam · ${formatTanggalPanjang(tanggal)}'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  // Nama yang benar-benar bertugas (pengganti kalau ada),
                  // sama dengan isi notifikasi dan teks WA.
                  for (final nama in p.namaPetugasMalam(malam))
                    Chip(
                      avatar: const Icon(Icons.person, size: 18),
                      label: Text(nama),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Ringkasan extends StatelessWidget {
  const _Ringkasan({
    required this.ikon,
    required this.label,
    required this.nilai,
    this.onTap,
  });

  final IconData ikon;
  final String label;
  final String nilai;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(ikon, color: tema.colorScheme.primary),
              const SizedBox(height: 8),
              Text(
                nilai,
                style: tema.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(label, style: tema.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _Menu extends StatelessWidget {
  const _Menu({
    required this.ikon,
    required this.judul,
    required this.sub,
    required this.onTap,
  });

  final IconData ikon;
  final String judul;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Card(
      child: ListTile(
        leading: Icon(ikon),
        title: Text(judul),
        subtitle: Text(sub),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    ),
  );
}

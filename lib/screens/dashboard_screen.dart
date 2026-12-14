import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/ronda_config.dart';
import '../services/ronda_provider.dart';
import '../services/format.dart';
import '../services/pesan_ronda.dart';
import '../widgets/aksi.dart';
import '../tema/tema_controller.dart';
import '../tema/tema_papan.dart';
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

  /// Pemilih jam (format 24 jam). Setelah dipilih, semua pengingat
  /// dijadwalkan ulang ke jam baru.
  Future<void> _pilihJamPengingat(BuildContext context, RondaProvider p) async {
    final sekarang = p.jamPengingat;
    final dipilih = await showTimePicker(
      context: context,
      helpText: 'Jam pengingat di hari ronda',
      cancelText: 'Batal',
      confirmText: 'Simpan',
      initialTime: TimeOfDay(hour: sekarang.jam, minute: sekarang.menit),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (dipilih == null || !context.mounted) return;
    final baru = JamPengingat(dipilih.hour, dipilih.minute);
    await jalankanAksi(
      context,
      () => p.ubahJamPengingat(baru),
      pesanSukses:
          'Pengingat sekarang muncul pukul ${baru.label} '
          'di hari ronda.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RondaProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Ronda & Piket'),
        actions: [TombolTema(controller: context.read<TemaController>())],
      ),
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
                      merah: p.totalSisaDenda > 0,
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
                ikon: Icons.notifications_active_outlined,
                judul: 'Jam Pengingat',
                sub:
                    'Notifikasi otomatis pukul ${p.jamPengingat.label} '
                    'di hari ronda',
                onTap: () => _pilihJamPengingat(context, p),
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

    return _PapanJadwal(
      judul: malamIni ? 'Malam ini' : 'Berikutnya',
      tanggal: 'Malam ke-$malam · ${formatTanggalPanjang(tanggal)}',
      // Nama yang benar-benar bertugas (pengganti kalau ada),
      // sama dengan isi notifikasi dan teks WA.
      nama: p.namaPetugasMalam(malam),
      onTap: () => onBuka(malam),
    );
  }
}

/// Papan jadwal ala pos ronda: papan nama merah di atas, lalu daftar
/// petugas ditulis tangan di bidang papan berbingkai kayu.
class _PapanJadwal extends StatelessWidget {
  const _PapanJadwal({
    required this.judul,
    required this.tanggal,
    required this.nama,
    required this.onTap,
  });

  final String judul;
  final String tanggal;
  final List<String> nama;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final kayu = WarnaPapan.of(context).kayu;
    final tangan = tema.textTheme.titleMedium!;

    return Material(
      color: tema.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: kayu, width: 4),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: TemaPapan.merahPapan,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              child: Row(
                children: [
                  const Icon(Icons.nightlight_round, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'POS RONDA · ${judul.toUpperCase()}',
                      style: tangan.copyWith(
                        color: Colors.white,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.white),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tanggal,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final (i, n) in nama.indexed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        '${i + 1}. $n',
                        style: tangan.copyWith(fontSize: 24),
                      ),
                    ),
                ],
              ),
            ),
          ],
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
    this.merah = false,
    this.onTap,
  });

  final IconData ikon;
  final String label;
  final String nilai;

  /// Tampil sebagai catatan merah (misalnya masih ada denda).
  final bool merah;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final warna = merah
        ? WarnaPapan.of(context).tidakHadir
        : tema.colorScheme.onSurface;
    return Card(
      color: merah ? tema.colorScheme.errorContainer : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(ikon, color: warna),
              const SizedBox(height: 4),
              Text(
                nilai,
                style: tema.textTheme.headlineSmall?.copyWith(color: warna),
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

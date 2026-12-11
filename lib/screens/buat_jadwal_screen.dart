import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/ronda_config.dart';
import '../services/ronda_provider.dart';
import '../widgets/aksi.dart';
import '../services/format.dart';

/// Form membuat jadwal bergilir: tanggal mulai + jumlah malam.
class BuatJadwalScreen extends StatefulWidget {
  const BuatJadwalScreen({super.key});

  @override
  State<BuatJadwalScreen> createState() => _BuatJadwalScreenState();
}

class _BuatJadwalScreenState extends State<BuatJadwalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _jumlahMalam = TextEditingController(text: '14');
  DateTime _mulai = DateTime.now();
  bool _menyimpan = false;

  @override
  void dispose() {
    _jumlahMalam.dispose();
    super.dispose();
  }

  String? _validasiJumlah(String? v) {
    final n = int.tryParse(v?.trim() ?? '');
    if (n == null) return 'Jumlah malam wajib berupa angka.';
    if (n < 1 || n > 365) return 'Jumlah malam antara 1 sampai 365.';
    return null;
  }

  Future<void> _pilihTanggal() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: _mulai,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (hasil != null) setState(() => _mulai = hasil);
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<RondaProvider>();

    if (provider.jadwal.isNotEmpty) {
      final yakin = await konfirmasi(
        context,
        judul: 'Ganti jadwal lama?',
        pesan:
            'Jadwal lama beserta catatan kehadiran, riwayat denda yang sudah '
            'lunas, dan permintaan tukarnya akan dihapus.',
        tombolYa: 'Ganti',
      );
      if (!yakin || !mounted) return;
    }

    setState(() => _menyimpan = true);
    final berhasil = await jalankanAksi(
      context,
      () => provider.buatJadwal(_mulai, int.parse(_jumlahMalam.text.trim())),
      pesanSukses: 'Jadwal berhasil dibuat.',
    );
    if (!mounted) return;
    setState(() => _menyimpan = false);
    if (berhasil) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RondaProvider>();
    final aktif = p.anggotaAktif.length;
    final cukup = aktif >= RondaConfig.minimalAnggotaAktif;
    final alasanDenda = p.service.alasanTidakBisaGantiJadwal(p.jadwal);
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Buat Jadwal')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: cukup
                  ? tema.colorScheme.secondaryContainer
                  : tema.colorScheme.errorContainer,
              child: ListTile(
                leading: Icon(cukup ? Icons.check_circle : Icons.warning),
                title: Text('$aktif anggota aktif'),
                subtitle: Text(
                  cukup
                      ? '${RondaConfig.anggotaPerMalam} orang per malam, bergilir '
                            'sesuai nomor urut.'
                      : 'Minimal ${RondaConfig.minimalAnggotaAktif} anggota aktif '
                            'agar tidak ada yang bertugas dua malam berturut-turut.',
                ),
              ),
            ),
            if (alasanDenda != null) ...[
              const SizedBox(height: 8),
              Card(
                color: tema.colorScheme.errorContainer,
                child: ListTile(
                  leading: const Icon(Icons.money_off),
                  title: const Text('Ada denda belum lunas'),
                  subtitle: Text(alasanDenda),
                ),
              ),
            ],
            const SizedBox(height: 16),
            ListTile(
              shape: RoundedRectangleBorder(
                side: BorderSide(color: tema.colorScheme.outline),
                borderRadius: BorderRadius.circular(4),
              ),
              leading: const Icon(Icons.event),
              title: const Text('Tanggal mulai'),
              subtitle: Text(formatTanggalPanjang(_mulai)),
              trailing: const Icon(Icons.edit_calendar),
              onTap: _pilihTanggal,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _jumlahMalam,
              decoration: const InputDecoration(
                labelText: 'Jumlah malam',
                prefixIcon: Icon(Icons.nights_stay),
              ),
              keyboardType: TextInputType.number,
              validator: _validasiJumlah,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _menyimpan || !cukup || alasanDenda != null
                  ? null
                  : _simpan,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Buat jadwal bergilir'),
            ),
          ],
        ),
      ),
    );
  }
}

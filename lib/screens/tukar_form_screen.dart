import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/jadwal_tugas.dart';
import '../services/ronda_provider.dart';
import '../widgets/aksi.dart';
import '../services/format.dart';

/// Form mengajukan tukar: pilih pemohon + malamnya, target + malamnya.
class TukarFormScreen extends StatefulWidget {
  const TukarFormScreen({super.key});

  @override
  State<TukarFormScreen> createState() => _TukarFormScreenState();
}

class _TukarFormScreenState extends State<TukarFormScreen> {
  final _formKey = GlobalKey<FormState>();
  int? _pemohonId;
  int? _malamPemohon;
  int? _targetId;
  int? _malamTarget;
  bool _menyimpan = false;

  /// Malam milik [anggotaId] yang kehadirannya belum dicatat
  /// (yang sudah dicatat tidak boleh ditukar).
  List<int> _malamBisaDitukar(RondaProvider p, int? anggotaId) {
    if (anggotaId == null) return [];
    return p.malamAnggota(anggotaId).where((m) {
      final t = p.tugasMalam(m).firstWhere((t) => t.anggotaId == anggotaId);
      return t.status == StatusKehadiran.belumDicatat;
    }).toList();
  }

  String? _wajib(Object? v, String nama) =>
      v == null ? '$nama wajib dipilih.' : null;

  Future<void> _ajukan() async {
    if (!_formKey.currentState!.validate()) return;
    final p = context.read<RondaProvider>();
    setState(() => _menyimpan = true);
    final berhasil = await jalankanAksi(
      context,
      () => p.ajukanTukar(
        pemohonId: _pemohonId!,
        malamPemohon: _malamPemohon!,
        targetId: _targetId!,
        malamTarget: _malamTarget!,
      ),
      pesanSukses: 'Permintaan diajukan. Tunggu persetujuan target.',
    );
    if (!mounted) return;
    setState(() => _menyimpan = false);
    if (berhasil) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RondaProvider>();
    // Hanya anggota yang punya jadwal yang bisa ikut tukar.
    final peserta = p.anggota
        .where((a) => _malamBisaDitukar(p, a.id).isNotEmpty)
        .toList();

    DropdownMenuItem<int> malamItem(int m) => DropdownMenuItem(
      value: m,
      child: Text('Malam ke-$m · ${formatTanggalPendek(p.tanggalMalam(m)!)}'),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan Tukar Jadwal')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Pemohon', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: _pemohonId,
              decoration: const InputDecoration(labelText: 'Anggota pemohon'),
              items: [
                for (final a in peserta)
                  DropdownMenuItem(value: a.id, child: Text(a.nama)),
              ],
              onChanged: (v) => setState(() {
                _pemohonId = v;
                _malamPemohon = null;
              }),
              validator: (v) => _wajib(v, 'Pemohon'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              // Key berubah saat pemohon berubah -> dropdown dibuat ulang.
              key: ValueKey('malamPemohon$_pemohonId'),
              initialValue: _malamPemohon,
              decoration: const InputDecoration(labelText: 'Malam pemohon'),
              items: [
                for (final m in _malamBisaDitukar(p, _pemohonId)) malamItem(m),
              ],
              onChanged: (v) => setState(() => _malamPemohon = v),
              validator: (v) => _wajib(v, 'Malam pemohon'),
            ),
            const SizedBox(height: 24),
            Text(
              'Ditukar dengan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: _targetId,
              decoration: const InputDecoration(labelText: 'Anggota target'),
              items: [
                for (final a in peserta)
                  if (a.id != _pemohonId)
                    DropdownMenuItem(value: a.id, child: Text(a.nama)),
              ],
              onChanged: (v) => setState(() {
                _targetId = v;
                _malamTarget = null;
              }),
              validator: (v) {
                if (v != null && v == _pemohonId) {
                  return 'Tidak bisa tukar dengan diri sendiri.';
                }
                return _wajib(v, 'Target');
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              key: ValueKey('malamTarget$_targetId'),
              initialValue: _malamTarget,
              decoration: const InputDecoration(labelText: 'Malam target'),
              items: [
                for (final m in _malamBisaDitukar(p, _targetId)) malamItem(m),
              ],
              onChanged: (v) => setState(() => _malamTarget = v),
              validator: (v) => _wajib(v, 'Malam target'),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pemohon otomatis dianggap setuju. Target harus menyetujui di '
              'daftar tukar. Tukar yang membuat anggota bertugas dua malam '
              'berturut-turut akan ditolak.',
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _menyimpan ? null : _ajukan,
              icon: const Icon(Icons.send),
              label: const Text('Ajukan'),
            ),
          ],
        ),
      ),
    );
  }
}

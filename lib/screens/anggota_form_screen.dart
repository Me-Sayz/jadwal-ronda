import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/anggota.dart';
import '../services/ronda_provider.dart';
import '../widgets/aksi.dart';

/// Form tambah (anggota == null) atau ubah anggota.
class AnggotaFormScreen extends StatefulWidget {
  const AnggotaFormScreen({super.key, this.anggota});

  final Anggota? anggota;

  @override
  State<AnggotaFormScreen> createState() => _AnggotaFormScreenState();
}

class _AnggotaFormScreenState extends State<AnggotaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _noHp;
  late final TextEditingController _urutan;
  late bool _aktif;
  bool _menyimpan = false;

  bool get _modeUbah => widget.anggota != null;

  @override
  void initState() {
    super.initState();
    final a = widget.anggota;
    final semua = context.read<RondaProvider>().anggota;
    // Anggota baru otomatis dapat nomor urut berikutnya.
    final urutanBaru =
        semua.fold(0, (maks, x) => x.urutan > maks ? x.urutan : maks) + 1;
    _nama = TextEditingController(text: a?.nama ?? '');
    _noHp = TextEditingController(text: a?.noHp ?? '');
    _urutan = TextEditingController(text: '${a?.urutan ?? urutanBaru}');
    _aktif = a?.aktif ?? true;
  }

  @override
  void dispose() {
    // Controller wajib di-dispose supaya tidak bocor memori.
    _nama.dispose();
    _noHp.dispose();
    _urutan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    // validate() menjalankan semua validator dan menampilkan pesannya.
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<RondaProvider>();
    final data = Anggota(
      id: widget.anggota?.id,
      nama: _nama.text.trim(),
      noHp: _noHp.text.trim(),
      urutan: int.parse(_urutan.text.trim()),
      aktif: _aktif,
    );

    setState(() => _menyimpan = true);
    final berhasil = await jalankanAksi(
      context,
      () =>
          _modeUbah ? provider.ubahAnggota(data) : provider.tambahAnggota(data),
      pesanSukses: _modeUbah
          ? 'Data anggota diperbarui.'
          : 'Anggota ditambahkan.',
    );
    if (!mounted) return;
    setState(() => _menyimpan = false);
    if (berhasil) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.read<RondaProvider>();
    final service = p.service;

    return Scaffold(
      appBar: AppBar(
        title: Text(_modeUbah ? 'Ubah Anggota' : 'Tambah Anggota'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('namaField'),
              controller: _nama,
              decoration: const InputDecoration(
                labelText: 'Nama',
                prefixIcon: Icon(Icons.person),
              ),
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: service.validasiNama,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('noHpField'),
              controller: _noHp,
              decoration: const InputDecoration(
                labelText: 'No HP',
                hintText: '08xxxxxxxxxx',
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              validator: service.validasiNoHp,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('urutanField'),
              controller: _urutan,
              decoration: const InputDecoration(
                labelText: 'Nomor urut giliran',
                prefixIcon: Icon(Icons.format_list_numbered),
              ),
              keyboardType: TextInputType.number,
              validator: (v) => service.validasiUrutan(
                v,
                p.anggota,
                idSendiri: widget.anggota?.id,
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('Aktif'),
              subtitle: const Text('Anggota nonaktif tidak masuk jadwal baru'),
              value: _aktif,
              onChanged: (v) => setState(() => _aktif = v),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('simpanAnggota'),
              onPressed: _menyimpan ? null : _simpan,
              icon: _menyimpan
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}

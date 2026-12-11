import 'package:flutter/material.dart';

import '../services/ronda_service.dart';

/// Menjalankan aksi (simpan, hapus, tukar, ...) dan menampilkan hasilnya
/// lewat SnackBar. Pelanggaran aturan (AturanException) tampil sebagai
/// pesan merah. Mengembalikan true kalau berhasil.
Future<bool> jalankanAksi(
  BuildContext context,
  Future<void> Function() aksi, {
  String? pesanSukses,
}) async {
  // Ambil messenger & warna SEBELUM await (context bisa sudah tidak valid).
  final messenger = ScaffoldMessenger.of(context);
  final warnaError = Theme.of(context).colorScheme.error;
  try {
    await aksi();
    if (pesanSukses != null) {
      messenger.showSnackBar(SnackBar(content: Text(pesanSukses)));
    }
    return true;
  } on AturanException catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text(e.pesan), backgroundColor: warnaError),
    );
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(
        content: Text('Terjadi kesalahan: $e'),
        backgroundColor: warnaError,
      ),
    );
  }
  return false;
}

/// SnackBar pesan singkat (merah kalau [error]).
void tampilkanPesan(BuildContext context, String pesan, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(pesan),
      backgroundColor: error ? Theme.of(context).colorScheme.error : null,
    ),
  );
}

/// Dialog "yakin?" sederhana.
Future<bool> konfirmasi(
  BuildContext context, {
  required String judul,
  required String pesan,
  String tombolYa = 'Ya',
}) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(judul),
      content: Text(pesan),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(tombolYa),
        ),
      ],
    ),
  );
  return hasil ?? false;
}

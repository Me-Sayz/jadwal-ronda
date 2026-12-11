import 'package:flutter/material.dart';

/// Tampilan saat data sedang dimuat.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(),
        SizedBox(height: 16),
        Text('Memuat data...'),
      ],
    ),
  );
}

/// Tampilan saat terjadi error, dengan tombol coba lagi.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.pesan, this.onRetry});

  final String pesan;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme.error;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 64, color: warna),
            const SizedBox(height: 12),
            Text(
              'Terjadi kesalahan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(pesan, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tampilan saat datanya kosong.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.ikon,
    required this.judul,
    this.pesan,
    this.aksi,
  });

  final IconData ikon;
  final String judul;
  final String? pesan;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 72, color: tema.colorScheme.outline),
            const SizedBox(height: 12),
            Text(
              judul,
              style: tema.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (pesan != null) ...[
              const SizedBox(height: 8),
              Text(
                pesan!,
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (aksi != null) ...[const SizedBox(height: 16), aksi!],
          ],
        ),
      ),
    );
  }
}

/// Memilih tampilan yang tepat: loading -> error -> kosong -> isi.
/// Dipakai di semua layar supaya ketiga keadaan selalu ditangani.
class StateView extends StatelessWidget {
  const StateView({
    super.key,
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.isEmpty,
    required this.empty,
    required this.child,
  });

  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final bool isEmpty;
  final Widget empty;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const LoadingView();
    if (error != null) return ErrorView(pesan: error!, onRetry: onRetry);
    if (isEmpty) return empty;
    return child;
  }
}

<p align="center"><img src="assets/icon/logo.png" width="128" alt="Logo Jadwal Ronda"></p>

# Jadwal Ronda dan Piket

Aplikasi Flutter untuk mengatur jadwal ronda malam warga: anggota bertugas bergilir, bisa tukar jadwal dengan aturan, kehadiran dicatat, dan denda dihitung otomatis.

| | |
|---|---|
| Nama | Surya Adi Prayoga |
| NIM | 2401020092 |
| Kelas | TI PAGI3 (Jumat) |
| Mata kuliah | Pemrograman Mobile, UAS |
| Judul | Jadwal Ronda dan Piket (soal halaman 24) |

## Fitur

- **Anggota:** tambah, ubah, hapus, aktif/nonaktif. Nomor urut menentukan giliran. Form divalidasi (nama, No HP `08…`, nomor urut tidak boleh dobel).
- **Jadwal bergilir:** 4 orang per malam, dibuat otomatis untuk sejumlah malam mulai tanggal tertentu.
- **Detail malam:** catat kehadiran tiap petugas: *hadir*, *digantikan* (wajib pilih pengganti, tidak didenda), atau *tidak hadir* (didenda Rp50.000). Malam yang belum tiba belum bisa dicatat.
- **Tukar jadwal:** diajukan, lalu harus disetujui **kedua pihak**. Tukar ditolak kalau membuat satu nama muncul dua kali di satu malam, atau membuat seseorang bertugas dua malam berturut-turut.
- **Rekap denda:** total denda per anggota, **sudah dibayar**, dan **sisa**. Tiap denda bisa ditandai *lunas* (atau dibatalkan kalau salah tekan).
- **Bonus, pengingat sore hari:** notifikasi otomatis pukul 17.00 di hari ronda; jamnya bisa diubah lewat menu *Jam Pengingat* di dashboard. Diketuk, langsung membuka malam itu. Dari sana jadwal bisa dibagikan ke grup WhatsApp dengan tombol *Bagikan*.
- **Tampilan "papan pos ronda", tema terang dan gelap:** terang seperti papan kayu dengan kertas tempel, gelap seperti papan tulis kapur. Awalnya mengikuti pengaturan HP; ketuk ikon bulan/matahari di kanan atas dashboard untuk langsung berganti, dan pilihan itu tersimpan.
- Setiap layar menangani kondisi **kosong**, **loading**, dan **error**.

## Screenshot

| Dashboard | Anggota | Jadwal |
|---|---|---|
| ![Dashboard](docs/screenshots/01-dashboard.png) | ![Anggota](docs/screenshots/02-anggota.png) | ![Jadwal](docs/screenshots/03-jadwal.png) |

| Detail malam | Tukar jadwal | Tukar ditolak aturan |
|---|---|---|
| ![Detail malam](docs/screenshots/04-detail-malam.png) | ![Tukar](docs/screenshots/05-tukar.png) | ![Tukar ditolak](docs/screenshots/06-tukar-ditolak.png) |

| Rekap denda (lunas/sisa) | Pilih pengganti | Bonus: notifikasi |
|---|---|---|
| ![Rekap denda](docs/screenshots/07-rekap-denda.png) | ![Pilih pengganti](docs/screenshots/10-pilih-pengganti.png) | ![Notifikasi](docs/screenshots/08-notifikasi.png) |

| Bonus: bagikan ke WA |
|---|
| ![Bagikan](docs/screenshots/09-bagikan-wa.png) |

Tema gelap (papan kapur):

| Dashboard | Detail malam | Jadwal |
|---|---|---|
| ![Dashboard gelap](docs/screenshots/11-gelap-dashboard.png) | ![Detail gelap](docs/screenshots/11-gelap-detail.png) | ![Jadwal gelap](docs/screenshots/11-gelap-jadwal.png) |

## Unduh APK

Ada dua file di halaman [Releases v1.0.0](https://github.com/Me-Sayz/jadwal-ronda/releases/tag/v1.0.0):

| File | Untuk | Ukuran |
|---|---|---|
| [jadwal_ronda-1.0.0-arm64.apk](https://github.com/Me-Sayz/jadwal-ronda/releases/download/v1.0.0/jadwal_ronda-1.0.0-arm64.apk) | HP Android 64-bit (hampir semua HP sejak sekitar 2017), Android 7.0 ke atas | 19 MB |
| [jadwal_ronda-1.0.0-emulator-x86_64.apk](https://github.com/Me-Sayz/jadwal-ronda/releases/download/v1.0.0/jadwal_ronda-1.0.0-emulator-x86_64.apk) | Emulator Android di laptop/PC | 21 MB |

Unduh di HP Android, buka file-nya, lalu izinkan pemasangan dari sumber ini.

## Cara menjalankan

Kebutuhan: Flutter stable (diuji dengan Flutter 3.47 / Dart 3.13), Android SDK dengan platform **android-37**, dan HP Android atau emulator.

```bash
git clone https://github.com/Me-Sayz/jadwal-ronda.git
cd jadwal-ronda
flutter pub get
flutter run                 # jalankan di HP/emulator yang tersambung
flutter test                # 49 test
flutter build apk --release --split-per-abi --target-platform android-arm64,android-x64
                            # hasil: build/app/outputs/flutter-apk/app-arm64-v8a-release.apk (HP)
                            #        build/app/outputs/flutter-apk/app-x86_64-release.apk (emulator)
```

APK release ditandatangani dengan debug key, jadi bisa langsung dipasang ke HP (sideload) untuk uji coba, tapi bukan untuk Play Store.

Cara mencoba alur utama:
1. **Anggota:** tambah minimal 8 anggota aktif.
2. **Jadwal:** pilih *Buat jadwal*, tanggal mulai, dan jumlah malam.
3. Buka satu malam, lalu ketuk nama untuk mencatat kehadiran.
4. **Tukar jadwal:** ajukan, lalu setujui dari kedua pihak.
5. **Rekap denda:** lihat total dan sisa, ketuk nama anggota, lalu *Tandai lunas* untuk denda yang sudah dibayar.
6. Di Detail malam, ikon **lonceng** memunculkan notifikasi pengingat sekarang juga (untuk demo, tanpa menunggu jam pengingat). Ikon **share** membagikan jadwal ke WA.

## Struktur kode

```
lib/
  models/     Anggota, JadwalTugas, PermintaanTukar (semua punya toMap/fromMap)
  services/
    ronda_config.dart        semua angka aturan (lihat bagian "Mengubah aturan")
    ronda_service.dart       aturan bisnis murni: rotasi, validasi tukar, kehadiran, denda
    database_service.dart    sqflite: tabel anggota, jadwal_tugas, permintaan_tukar
    ronda_provider.dart      state (ChangeNotifier) yang dipakai semua layar
    pesan_ronda.dart         waktu pengingat dan teks yang dibagikan (Dart murni)
    notifikasi_service.dart  pembungkus plugin notifikasi lokal
  screens/    Dashboard, Anggota + form, Jadwal + buat jadwal, Detail malam,
              Tukar + form, Rekap denda
  widgets/    tampilan kosong/loading/error, chip status, helper aksi
  tema/       style papan pos ronda (terang + gelap) dan pilihan tema yang disimpan
test/         unit test aturan, test provider dengan database sungguhan (ffi), widget test
```

Stack: Flutter + Dart 3, **Provider** untuk state, **sqflite** untuk database lokal, Navigator biasa, `flutter_local_notifications` + `timezone` untuk pengingat, `share_plus` untuk bagikan, `shared_preferences` untuk menyimpan pilihan tema. Font tulisan tangan [Patrick Hand](https://fonts.google.com/specimen/Patrick+Hand) (SIL OFL 1.1) disimpan di dalam aplikasi supaya tetap tampil saat offline.

### Rumus rotasi

Anggota aktif diurutkan menurut nomor urut, jumlahnya `N`. Malam ke-`n` (dihitung dari 0) diisi anggota ke-`(n × 4 + i) mod N` untuk `i = 0..3`. Contoh soal: 12 anggota, maka anggota 1 bertugas di malam 1, 4, 7, dan seterusnya (siklus `N / gcd(N, 4)` = 3 malam).

## Pengujian

`flutter test` menjalankan **49 test**, semuanya lulus. `flutter analyze` tidak menemukan masalah.

Tiga contoh uji dari soal halaman 24 ada di `test/ronda_service_test.dart`, grup *Contoh uji dari soal*:
1. 12 anggota: anggota 1 bertugas di malam 1, 4, 7.
2. Anggota 1 (malam 4) tukar dengan anggota 5 (malam 2): **ditolak**, karena anggota 1 jadi bertugas di malam 1 dan 2 berturut-turut.
3. Tidak hadir 2 kali tanpa pengganti: denda Rp100.000.

Selain itu ada test rotasi, tukar jadwal, kehadiran (termasuk malam yang belum tiba), denda dan pelunasannya, migrasi database versi 1 ke 2, validasi form, model, provider dengan database SQLite sungguhan (in-memory), alur tambah anggota di UI, fungsi pengingat dan pengaturan jamnya, serta penyimpanan dan pergantian tema terang/gelap.

## Mengubah aturan

Semua angka aturan ada di satu tempat, `lib/services/ronda_config.dart`:

```dart
static const int anggotaPerMalam = 4;     // orang per malam
static const int dendaTidakHadir = 50000; // denda tidak hadir
static const int jamPengingat = 17;       // jam notifikasi
```

Ubah satu baris, lalu jalankan `flutter test`. Minimal anggota aktif (`2 × anggotaPerMalam`) ikut berubah sendiri. Test yang angkanya ditulis langsung (misalnya hasil contoh soal "Rp100.000" atau "malam 1, 4, 7") memang akan gagal: itu tanda aturannya berubah, dan angka harapan di test perlu disesuaikan.

## Asumsi

1. **Aplikasi offline, dipakai satu pengurus di satu HP.** Semua data disimpan di database lokal (sqflite), tanpa server. Persetujuan tukar dari kedua pihak dicatat oleh pengurus di HP-nya, setelah kedua anggota setuju secara langsung atau lewat WA.
2. **Minimal 8 anggota aktif.** Dua malam berturut-turut butuh 2 × 4 = 8 orang berbeda. Dengan kurang dari 8, rotasi pasti membuat seseorang bertugas dua malam berturut-turut, jadi pembuatan jadwal ditolak.
3. **Satu malam = satu tanggal.** Malam ke-1 adalah tanggal mulai, malam berikutnya maju satu hari.
4. **Membuat jadwal baru mengganti jadwal lama**, termasuk catatan kehadiran dan permintaan tukarnya. Karena itu jadwal baru **ditolak selama masih ada denda yang belum lunas**, supaya utang denda tidak hilang. Riwayat denda yang sudah lunas ikut terhapus. Aplikasi meminta konfirmasi dulu.
5. **Tukar hanya untuk malam yang kehadirannya belum dicatat.** Malam yang sudah lewat dan dicatat tidak bisa ditukar.
6. **Pengganti** harus anggota yang malam itu belum bertugas. Anggota yang digantikan tidak didenda. Aturan "tidak boleh dua malam berturut-turut" berlaku untuk **jadwal dan tukar jadwal**, tidak untuk pengganti darurat: dengan 12 anggota, semua calon pengganti pasti bertugas di malam sebelum atau sesudahnya, jadi kalau dilarang, tidak ada yang bisa menggantikan. Calon seperti itu diberi keterangan merah di pilihan pengganti.
7. **Anggota yang sudah punya jadwal tidak bisa dihapus**, supaya riwayat dan rekap denda tidak rusak. Anggota bisa dinonaktifkan; ia tidak ikut jadwal berikutnya.
8. **Kehadiran dicatat pada hari ronda atau sesudahnya.** Malam yang belum tiba tidak bisa dicatat. Kehadiran yang dendanya sudah lunas tidak bisa diubah sebelum tanda lunasnya dibatalkan.
9. **Pengingat (bonus)** muncul otomatis di HP pengurus pada hari ronda, bawaannya pukul 17.00, berisi nama petugas malam itu. Jamnya bisa diganti lewat menu *Jam Pengingat* (pemilih jam 24 jam); pilihan disimpan di HP dan semua pengingat langsung dijadwalkan ulang. Kalau jam baru sudah lewat untuk hari ini, pengingat hari ini tidak dikirim, mulai berlaku besok. Pengurus lalu membagikannya ke grup WA dengan tombol *Bagikan*. Notifikasi memakai mode *inexact* Android, jadi bisa meleset beberapa menit, tapi tidak perlu izin alarm khusus. Yang dipasang hanya 14 malam terdekat (bukan seluruh jadwal, yang bisa sampai 365 malam), dan diperbarui setiap aplikasi dibuka, setiap jadwal berubah, dan setelah HP restart.

## Pengembangan berikutnya

- **Mode HP anggota:** setiap anggota memasang aplikasi dan menerima pengingatnya sendiri. Ini butuh data bersama di server (misalnya backend + push notification), sehingga keluar dari lingkup aplikasi offline ini.
- Ekspor rekap denda ke PDF atau spreadsheet.
- Mengirim pesan WA langsung ke nomor tiap petugas (`wa.me/<nomor>`).

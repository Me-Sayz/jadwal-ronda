import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/anggota.dart';
import '../models/jadwal_tugas.dart';
import '../models/permintaan_tukar.dart';

/// Satu-satunya kelas yang berbicara dengan database sqflite.
/// Isinya hanya simpan/ambil data, TIDAK ada aturan bisnis
/// (aturan bisnis ada di RondaService).
class DatabaseService {
  DatabaseService({this.factoryKhusus, this.pathKhusus});

  /// Bisa diganti saat test (pakai database di memori).
  /// null = pakai sqflite biasa di HP.
  final DatabaseFactory? factoryKhusus;
  final String? pathKhusus; // null = file biasa di HP
  Database? _db;

  static const _namaFile = 'jadwal_ronda.db';

  /// Versi 2: kolom denda_lunas di jadwal_tugas.
  static const _versi = 2;

  /// Buka database sekali, lalu dipakai ulang.
  Future<Database> get db async {
    if (_db != null) return _db!;
    final factory = factoryKhusus ?? databaseFactory;
    final path =
        pathKhusus ?? p.join(await factory.getDatabasesPath(), _namaFile);
    _db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _versi,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _buatTabel,
        onUpgrade: _perbarui,
      ),
    );
    return _db!;
  }

  /// Dipanggil sekali saat database pertama kali dibuat di HP.
  Future<void> _buatTabel(Database db, int versi) async {
    await db.execute('''
      CREATE TABLE anggota (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        no_hp TEXT NOT NULL,
        urutan INTEGER NOT NULL UNIQUE,
        aktif INTEGER NOT NULL DEFAULT 1
      )''');
    await db.execute('''
      CREATE TABLE jadwal_tugas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        malam_ke INTEGER NOT NULL,
        tanggal TEXT NOT NULL,
        anggota_id INTEGER NOT NULL REFERENCES anggota(id),
        status TEXT NOT NULL,
        pengganti_id INTEGER REFERENCES anggota(id),
        denda_lunas INTEGER NOT NULL DEFAULT 0
      )''');
    await db.execute('''
      CREATE TABLE permintaan_tukar (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pemohon_id INTEGER NOT NULL REFERENCES anggota(id),
        malam_pemohon INTEGER NOT NULL,
        target_id INTEGER NOT NULL REFERENCES anggota(id),
        malam_target INTEGER NOT NULL,
        setuju_pemohon INTEGER NOT NULL,
        setuju_target INTEGER NOT NULL,
        status TEXT NOT NULL
      )''');
  }

  /// HP yang sudah memasang versi lama: tambah kolom baru tanpa
  /// menghapus data yang sudah ada.
  Future<void> _perbarui(Database db, int versiLama, int versiBaru) async {
    if (versiLama < 2) {
      await db.execute(
        'ALTER TABLE jadwal_tugas '
        'ADD COLUMN denda_lunas INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  Future<void> tutup() async {
    await _db?.close();
    _db = null;
  }

  // ------------------------------ Anggota ------------------------------

  Future<List<Anggota>> semuaAnggota() async {
    final rows = await (await db).query('anggota', orderBy: 'urutan');
    return rows.map(Anggota.fromMap).toList();
  }

  /// Mengembalikan anggota yang sudah punya id dari database.
  Future<Anggota> tambahAnggota(Anggota a) async {
    final map = a.toMap()..remove('id'); // id dibuat otomatis
    final id = await (await db).insert('anggota', map);
    return a.copyWith(id: id);
  }

  Future<void> ubahAnggota(Anggota a) async {
    await (await db).update(
      'anggota',
      a.toMap(),
      where: 'id = ?',
      whereArgs: [a.id],
    );
  }

  Future<void> hapusAnggota(int id) async {
    await (await db).delete('anggota', where: 'id = ?', whereArgs: [id]);
  }

  // ------------------------------- Jadwal -------------------------------

  Future<List<JadwalTugas>> semuaJadwal() async {
    final rows = await (await db).query(
      'jadwal_tugas',
      orderBy: 'malam_ke, id',
    );
    return rows.map(JadwalTugas.fromMap).toList();
  }

  /// Hapus jadwal lama (dan permintaan tukarnya), lalu simpan jadwal baru.
  /// Dibungkus transaction: kalau gagal di tengah, tidak ada yang berubah.
  Future<void> gantiJadwal(List<JadwalTugas> jadwalBaru) async {
    await (await db).transaction((txn) async {
      await txn.delete('permintaan_tukar');
      await txn.delete('jadwal_tugas');
      final batch = txn.batch();
      for (final j in jadwalBaru) {
        batch.insert('jadwal_tugas', j.toMap()..remove('id'));
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> ubahJadwal(JadwalTugas j) async {
    await (await db).update(
      'jadwal_tugas',
      j.toMap(),
      where: 'id = ?',
      whereArgs: [j.id],
    );
  }

  // --------------------------- Tukar jadwal ----------------------------

  Future<List<PermintaanTukar>> semuaPermintaan() async {
    final rows = await (await db).query('permintaan_tukar', orderBy: 'id DESC');
    return rows.map(PermintaanTukar.fromMap).toList();
  }

  Future<PermintaanTukar> tambahPermintaan(PermintaanTukar pt) async {
    final id = await (await db).insert(
      'permintaan_tukar',
      pt.toMap()..remove('id'),
    );
    return pt.copyWith(id: id);
  }

  Future<void> ubahPermintaan(PermintaanTukar pt) async {
    await (await db).update(
      'permintaan_tukar',
      pt.toMap(),
      where: 'id = ?',
      whereArgs: [pt.id],
    );
  }

  Future<void> hapusPermintaan(int id) async {
    await (await db).delete(
      'permintaan_tukar',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Simpan hasil tukar: dua baris jadwal berubah + status permintaan,
  /// semuanya dalam satu transaction.
  Future<void> simpanTukar(
    List<JadwalTugas> barisBerubah,
    PermintaanTukar pt,
  ) async {
    await (await db).transaction((txn) async {
      for (final j in barisBerubah) {
        await txn.update(
          'jadwal_tugas',
          j.toMap(),
          where: 'id = ?',
          whereArgs: [j.id],
        );
      }
      await txn.update(
        'permintaan_tukar',
        pt.toMap(),
        where: 'id = ?',
        whereArgs: [pt.id],
      );
    });
  }
}

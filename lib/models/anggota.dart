/// Satu orang anggota banjar/kos yang ikut ronda.
class Anggota {
  final int? id; // null kalau belum disimpan ke database
  final String nama;
  final String noHp;
  final int urutan; // nomor urut giliran ronda (1, 2, 3, ...)
  final bool aktif; // anggota nonaktif tidak masuk jadwal

  const Anggota({
    this.id,
    required this.nama,
    required this.noHp,
    required this.urutan,
    this.aktif = true,
  });

  /// Ubah objek menjadi Map untuk disimpan ke sqflite.
  /// sqflite tidak punya tipe bool, jadi aktif disimpan sebagai 1/0.
  Map<String, dynamic> toMap() => {
    'id': id,
    'nama': nama,
    'no_hp': noHp,
    'urutan': urutan,
    'aktif': aktif ? 1 : 0,
  };

  /// Kebalikan toMap: baris database menjadi objek Anggota.
  factory Anggota.fromMap(Map<String, dynamic> map) => Anggota(
    id: map['id'] as int?,
    nama: map['nama'] as String,
    noHp: map['no_hp'] as String,
    urutan: map['urutan'] as int,
    aktif: (map['aktif'] as int) == 1,
  );

  Anggota copyWith({
    int? id,
    String? nama,
    String? noHp,
    int? urutan,
    bool? aktif,
  }) => Anggota(
    id: id ?? this.id,
    nama: nama ?? this.nama,
    noHp: noHp ?? this.noHp,
    urutan: urutan ?? this.urutan,
    aktif: aktif ?? this.aktif,
  );

  @override
  String toString() => 'Anggota($id, $nama, urutan $urutan)';
}

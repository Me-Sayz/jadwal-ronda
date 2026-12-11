/// Status kehadiran satu anggota di satu malam.
enum StatusKehadiran {
  belumDicatat('Belum dicatat'),
  hadir('Hadir'),
  digantikan('Digantikan'),
  tidakHadir('Tidak hadir');

  const StatusKehadiran(this.label);
  final String label; // teks yang tampil di layar

  /// Dari teks di database (misalnya 'hadir') kembali ke enum.
  static StatusKehadiran dariNama(String nama) =>
      StatusKehadiran.values.firstWhere((s) => s.name == nama);
}

/// Satu baris jadwal = satu anggota bertugas di satu malam.
/// Jadi satu malam punya 4 baris (sesuai RondaConfig.anggotaPerMalam).
class JadwalTugas {
  final int? id;
  final int malamKe; // mulai dari 1 (malam ke-1, ke-2, ...)
  final DateTime tanggal;
  final int anggotaId;
  final StatusKehadiran status;
  final int? penggantiId; // wajib diisi kalau status = digantikan

  /// Denda (hanya untuk status tidak hadir) sudah dibayar atau belum.
  final bool dendaLunas;

  const JadwalTugas({
    this.id,
    required this.malamKe,
    required this.tanggal,
    required this.anggotaId,
    this.status = StatusKehadiran.belumDicatat,
    this.penggantiId,
    this.dendaLunas = false,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'malam_ke': malamKe,
    'tanggal': formatTanggal(tanggal),
    'anggota_id': anggotaId,
    'status': status.name,
    'pengganti_id': penggantiId,
    'denda_lunas': dendaLunas ? 1 : 0,
  };

  factory JadwalTugas.fromMap(Map<String, dynamic> map) => JadwalTugas(
    id: map['id'] as int?,
    malamKe: map['malam_ke'] as int,
    tanggal: DateTime.parse(map['tanggal'] as String),
    anggotaId: map['anggota_id'] as int,
    status: StatusKehadiran.dariNama(map['status'] as String),
    penggantiId: map['pengganti_id'] as int?,
    dendaLunas: (map['denda_lunas'] as int? ?? 0) == 1,
  );

  /// copyWith biasa tidak bisa mengosongkan penggantiId (null berarti
  /// "tidak diubah"), jadi ada flag hapusPengganti.
  JadwalTugas copyWith({
    int? id,
    int? malamKe,
    DateTime? tanggal,
    int? anggotaId,
    StatusKehadiran? status,
    int? penggantiId,
    bool hapusPengganti = false,
    bool? dendaLunas,
  }) => JadwalTugas(
    id: id ?? this.id,
    malamKe: malamKe ?? this.malamKe,
    tanggal: tanggal ?? this.tanggal,
    anggotaId: anggotaId ?? this.anggotaId,
    status: status ?? this.status,
    penggantiId: hapusPengganti ? null : (penggantiId ?? this.penggantiId),
    dendaLunas: dendaLunas ?? this.dendaLunas,
  );

  @override
  String toString() =>
      'JadwalTugas(malam $malamKe, anggota $anggotaId, ${status.name})';
}

/// Tanggal jadi teks 'yyyy-MM-dd' (tanpa jam) untuk disimpan di database.
String formatTanggal(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-'
    '${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}';

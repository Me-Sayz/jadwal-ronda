enum StatusTukar {
  menunggu('Menunggu persetujuan'),
  disetujui('Disetujui'),
  ditolak('Ditolak');

  const StatusTukar(this.label);
  final String label;

  static StatusTukar dariNama(String nama) =>
      StatusTukar.values.firstWhere((s) => s.name == nama);
}

/// Permintaan tukar jadwal: pemohon di malamPemohon bertukar dengan
/// target di malamTarget. Harus disetujui KEDUA pihak.
class PermintaanTukar {
  final int? id;
  final int pemohonId;
  final int malamPemohon;
  final int targetId;
  final int malamTarget;
  final bool setujuPemohon;
  final bool setujuTarget;
  final StatusTukar status;

  const PermintaanTukar({
    this.id,
    required this.pemohonId,
    required this.malamPemohon,
    required this.targetId,
    required this.malamTarget,
    this.setujuPemohon = true, // yang mengajukan otomatis setuju
    this.setujuTarget = false,
    this.status = StatusTukar.menunggu,
  });

  bool get disetujuiKeduanya => setujuPemohon && setujuTarget;

  Map<String, dynamic> toMap() => {
    'id': id,
    'pemohon_id': pemohonId,
    'malam_pemohon': malamPemohon,
    'target_id': targetId,
    'malam_target': malamTarget,
    'setuju_pemohon': setujuPemohon ? 1 : 0,
    'setuju_target': setujuTarget ? 1 : 0,
    'status': status.name,
  };

  factory PermintaanTukar.fromMap(Map<String, dynamic> map) => PermintaanTukar(
    id: map['id'] as int?,
    pemohonId: map['pemohon_id'] as int,
    malamPemohon: map['malam_pemohon'] as int,
    targetId: map['target_id'] as int,
    malamTarget: map['malam_target'] as int,
    setujuPemohon: (map['setuju_pemohon'] as int) == 1,
    setujuTarget: (map['setuju_target'] as int) == 1,
    status: StatusTukar.dariNama(map['status'] as String),
  );

  PermintaanTukar copyWith({
    int? id,
    bool? setujuPemohon,
    bool? setujuTarget,
    StatusTukar? status,
  }) => PermintaanTukar(
    id: id ?? this.id,
    pemohonId: pemohonId,
    malamPemohon: malamPemohon,
    targetId: targetId,
    malamTarget: malamTarget,
    setujuPemohon: setujuPemohon ?? this.setujuPemohon,
    setujuTarget: setujuTarget ?? this.setujuTarget,
    status: status ?? this.status,
  );
}

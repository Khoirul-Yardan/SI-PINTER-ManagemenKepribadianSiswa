class ActionLog {
  final String id;
  final String violationId;
  final String jenisTindakan;
  final String? deskripsi;
  final DateTime tanggalTindakan;
  final String guruBkId;
  final String? guruBkNama; // Nama guru BK yang menindak
  final String? guruInputId; // ID guru yang melapor
  final String? guruInputNama; // Nama guru yang melapor
  final String status; // 'pending', 'selesai', 'dibatalkan'
  final DateTime createdAt;

  ActionLog({
    required this.id,
    required this.violationId,
    required this.jenisTindakan,
    this.deskripsi,
    required this.tanggalTindakan,
    required this.guruBkId,
    this.guruBkNama,
    this.guruInputId,
    this.guruInputNama,
    this.status = 'pending',
    required this.createdAt,
  });

  factory ActionLog.fromMap(Map<String, dynamic> map, String id) {
    return ActionLog(
      id: id,
      violationId: map['violation_id'] ?? '',
      jenisTindakan: map['jenis_tindakan'] ?? '',
      deskripsi: map['deskripsi'],
      tanggalTindakan: DateTime.parse(map['tanggal_tindakan'] ?? DateTime.now().toIso8601String()),
      guruBkId: map['guru_bk_id'] ?? '',
      guruBkNama: map['guru_bk_nama'],
      guruInputId: map['guru_input_id'],
      guruInputNama: map['guru_input_nama'],
      status: map['status'] ?? 'pending',
      createdAt: DateTime.parse(map['created_at'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'violation_id': violationId,
      'jenis_tindakan': jenisTindakan,
      'deskripsi': deskripsi,
      'tanggal_tindakan': tanggalTindakan.toIso8601String(),
      'guru_bk_id': guruBkId,
      'guru_bk_nama': guruBkNama,
      'guru_input_id': guruInputId,
      'guru_input_nama': guruInputNama,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

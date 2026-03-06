class GuruRole {
  final String id;
  final String guruId;
  final String tahunPelajaran;
  final String role; // 'mapel', 'bk', 'ketertiban', 'wali_kelas'
  final String? kelasAssigned;
  final DateTime createdAt;
  final DateTime updatedAt;

  GuruRole({
    required this.id,
    required this.guruId,
    required this.tahunPelajaran,
    required this.role,
    this.kelasAssigned,
    required this.createdAt,
    required this.updatedAt,
  });

  factory GuruRole.fromMap(Map<String, dynamic> map, String id) {
    return GuruRole(
      id: id,
      guruId: map['guru_id'] ?? '',
      tahunPelajaran: map['tahun_pelajaran'] ?? '',
      role: map['role'] ?? '',
      kelasAssigned: map['kelas_assigned'],
      createdAt: DateTime.parse(map['created_at'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(map['updated_at'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'guru_id': guruId,
      'tahun_pelajaran': tahunPelajaran,
      'role': role,
      'kelas_assigned': kelasAssigned,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  bool get isWaliKelas => role == 'wali_kelas';
  bool get isBK => role == 'bk';
  bool get isKetertiban => role == 'ketertiban';
  bool get isMapel => role == 'mapel';
}

/// Model untuk Kelas
class Kelas {
  final String id;
  final String namaKelas;
  final DateTime createdAt;
  final DateTime updatedAt;

  Kelas({
    required this.id,
    required this.namaKelas,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Kelas.fromMap(Map<String, dynamic> map, String id) {
    return Kelas(
      id: id,
      namaKelas: map['nama_kelas'] ?? '',
      createdAt: DateTime.parse(map['created_at'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(map['updated_at'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toMap() => {
    'nama_kelas': namaKelas,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };
}

/// Model untuk Kelas per Tahun Pelajaran
class KelasTahun {
  final String id;
  final String kelasId;
  final String tahunPelajaran;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  // Extended data (optional)
  final String? namaKelas;
  final List<String>? waliGuruIds;
  final List<String>? bkGuruIds;

  KelasTahun({
    required this.id,
    required this.kelasId,
    required this.tahunPelajaran,
    required this.createdAt,
    required this.updatedAt,
    this.namaKelas,
    this.waliGuruIds,
    this.bkGuruIds,
  });

  factory KelasTahun.fromMap(Map<String, dynamic> map, String id) {
    return KelasTahun(
      id: id,
      kelasId: map['kelas_id'] ?? '',
      tahunPelajaran: map['tahun_pelajaran'] ?? '',
      createdAt: DateTime.parse(map['created_at'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(map['updated_at'] ?? DateTime.now().toIso8601String()),
      namaKelas: map['kelas']?['nama_kelas'],
    );
  }

  Map<String, dynamic> toMap() => {
    'kelas_id': kelasId,
    'tahun_pelajaran': tahunPelajaran,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };
}

/// Model untuk Wali Kelas assignment
class KelasWali {
  final String id;
  final String kelasTahunId;
  final String guruId;
  final String? guruNama;
  final DateTime assignedAt;

  KelasWali({
    required this.id,
    required this.kelasTahunId,
    required this.guruId,
    this.guruNama,
    required this.assignedAt,
  });

  factory KelasWali.fromMap(Map<String, dynamic> map, String id) {
    return KelasWali(
      id: id,
      kelasTahunId: map['kelas_tahun_id'] ?? '',
      guruId: map['guru_id'] ?? '',
      guruNama: map['guru']?['nama'] ?? map['users']?['nama'],
      assignedAt: DateTime.parse(map['assigned_at'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toMap() => {
    'kelas_tahun_id': kelasTahunId,
    'guru_id': guruId,
    'assigned_at': assignedAt.toIso8601String(),
  };
}

/// Model untuk Guru BK assignment
class KelasBK {
  final String id;
  final String kelasTahunId;
  final String guruId;
  final String? guruNama;
  final DateTime assignedAt;

  KelasBK({
    required this.id,
    required this.kelasTahunId,
    required this.guruId,
    this.guruNama,
    required this.assignedAt,
  });

  factory KelasBK.fromMap(Map<String, dynamic> map, String id) {
    return KelasBK(
      id: id,
      kelasTahunId: map['kelas_tahun_id'] ?? '',
      guruId: map['guru_id'] ?? '',
      guruNama: map['guru']?['nama'] ?? map['users']?['nama'],
      assignedAt: DateTime.parse(map['assigned_at'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toMap() => {
    'kelas_tahun_id': kelasTahunId,
    'guru_id': guruId,
    'assigned_at': assignedAt.toIso8601String(),
  };
}

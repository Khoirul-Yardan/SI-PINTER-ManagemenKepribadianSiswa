class Violation {
  final String id;
  final String studentId;
  final String jenisPerlanggaran;
  final String? deskripsi;
  final String? tingkatBerat; // 'Ringan', 'Sedang', 'Berat'
  final int skorPerlanggaran;
  final DateTime tanggalPerlanggaran;
  final String? tempatKejadian;
  final String guruInputId;
  final String guruInputNama; // Nama guru yang input pelanggaran
  final DateTime createdAt;

  Violation({
    required this.id,
    required this.studentId,
    required this.jenisPerlanggaran,
    this.deskripsi,
    this.tingkatBerat,
    required this.skorPerlanggaran,
    required this.tanggalPerlanggaran,
    this.tempatKejadian,
    required this.guruInputId,
    this.guruInputNama = '',
    required this.createdAt,
  });

  factory Violation.fromMap(Map<String, dynamic> map, String id) {
    return Violation(
      id: id,
      studentId: map['student_id'] ?? '',
      jenisPerlanggaran: map['jenis_pelanggaran'] ?? '',
      deskripsi: map['deskripsi'],
      tingkatBerat: map['tingkat_berat'],
      skorPerlanggaran: map['skor_pelanggaran'] ?? 0,
      tanggalPerlanggaran: DateTime.parse(map['tanggal_pelanggaran'] ?? DateTime.now().toIso8601String()),
      tempatKejadian: map['tempat_kejadian'],
      guruInputId: map['guru_input_id'] ?? '',
      guruInputNama: map['guru_input_nama'] ?? '',
      createdAt: DateTime.parse(map['created_at'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'student_id': studentId,
      'jenis_pelanggaran': jenisPerlanggaran,
      'deskripsi': deskripsi,
      'tingkat_berat': tingkatBerat,
      'skor_pelanggaran': skorPerlanggaran,
      'tanggal_pelanggaran': tanggalPerlanggaran.toIso8601String(),
      'tempat_kejadian': tempatKejadian,
      'guru_input_id': guruInputId,
      'guru_input_nama': guruInputNama,
      'created_at': createdAt.toIso8601String(),
    };
  }
}


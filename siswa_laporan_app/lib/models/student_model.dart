class Student {
  final String id;
  final String nisn;
  final String namaLengkap;
  final String? jenisKelamin; // 'Laki-laki', 'Perempuan'
  final String kelas;
  final String? tahunPelajaran; // '2024/2025', '2025/2026', dll
  final int? nomorAbsen;
  final DateTime? tanggalLahir;
  final String? alamat;
  final String? namaWali;
  final String? noTeleponWali;
  final String? kelasId; // FK to kelas_wali table
  final DateTime createdAt;

  Student({
    required this.id,
    required this.nisn,
    required this.namaLengkap,
    this.jenisKelamin,
    required this.kelas,
    this.tahunPelajaran,
    this.nomorAbsen,
    this.tanggalLahir,
    this.alamat,
    this.namaWali,
    this.noTeleponWali,
    this.kelasId,
    required this.createdAt,
  });

  factory Student.fromMap(Map<String, dynamic> map, String id) {
    return Student(
      id: id,
      nisn: map['nisn'] ?? '',
      namaLengkap: map['nama_lengkap'] ?? '',
      jenisKelamin: map['jenis_kelamin'],
      kelas: map['kelas'] ?? '',
      tahunPelajaran: map['tahun_pelajaran'],
      nomorAbsen: map['nomor_absen'],
      tanggalLahir: map['tanggal_lahir'] != null 
          ? DateTime.parse(map['tanggal_lahir'])
          : null,
      alamat: map['alamat'],
      namaWali: map['nama_wali'],
      noTeleponWali: map['no_telepon_wali'],
      kelasId: map['kelas_id'],
      createdAt: DateTime.parse(map['created_at'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nisn': nisn,
      'nama_lengkap': namaLengkap,
      'jenis_kelamin': jenisKelamin,
      'kelas': kelas,
      'tahun_pelajaran': tahunPelajaran,
      'nomor_absen': nomorAbsen,
      'tanggal_lahir': tanggalLahir?.toIso8601String(),
      'alamat': alamat,
      'nama_wali': namaWali,
      'no_telepon_wali': noTeleponWali,
      'kelas_id': kelasId,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

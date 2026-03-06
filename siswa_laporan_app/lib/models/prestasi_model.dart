class Prestasi {
  final String id;
  final String siswaId;
  final String guruId;
  final String namaPrestasi;
  final String deskripsi;
  final DateTime tanggalPrestasi;
  final String tingkatPrestasi; // Sekolah, Kabupaten, Provinsi, Nasional
  final String? hasilPrestasi; // Juara 1, Juara 2, Peserta, dll
  final String tahunPelajaran;
  final DateTime createdAt;
  final String? createdByNama; // For display only - guru name

  Prestasi({
    required this.id,
    required this.siswaId,
    required this.guruId,
    required this.namaPrestasi,
    required this.deskripsi,
    required this.tanggalPrestasi,
    required this.tingkatPrestasi,
    this.hasilPrestasi,
    required this.tahunPelajaran,
    required this.createdAt,
    this.createdByNama,
  });

  factory Prestasi.fromMap(Map<String, dynamic> map, String id) {
    return Prestasi(
      id: id,
      siswaId: map['siswa_id'] ?? '',
      guruId: map['guru_id'] ?? '',
      namaPrestasi: map['nama_prestasi'] ?? '',
      deskripsi: map['deskripsi'] ?? '',
      tanggalPrestasi: map['tanggal_prestasi'] != null
          ? DateTime.parse(map['tanggal_prestasi'])
          : DateTime.now(),
      tingkatPrestasi: map['tingkat_prestasi'] ?? 'Sekolah',
      hasilPrestasi: map['hasil_prestasi'],
      tahunPelajaran: map['tahun_pelajaran'] ?? '',
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
      createdByNama: map['guru']?['nama'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'siswa_id': siswaId,
      'guru_id': guruId,
      'nama_prestasi': namaPrestasi,
      'deskripsi': deskripsi,
      'tanggal_prestasi': tanggalPrestasi.toIso8601String(),
      'tingkat_prestasi': tingkatPrestasi,
      'hasil_prestasi': hasilPrestasi,
      'tahun_pelajaran': tahunPelajaran,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

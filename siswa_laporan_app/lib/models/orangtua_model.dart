class Orangtua {
  final String id;
  final String nama;
  final String email;
  final String? phone;
  final String? address;
  final String? pekerjaan;
  final String? hubunganDenganSiswa; // Ortu/Wali/Lainnya
  final DateTime createdAt;
  final String createdBy; // ID operator yang membuat

  Orangtua({
    required this.id,
    required this.nama,
    required this.email,
    this.phone,
    this.address,
    this.pekerjaan,
    this.hubunganDenganSiswa,
    required this.createdAt,
    required this.createdBy,
  });

  factory Orangtua.fromMap(Map<String, dynamic> map, String id) {
    return Orangtua(
      id: id,
      nama: map['nama'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'],
      address: map['address'],
      pekerjaan: map['pekerjaan'],
      hubunganDenganSiswa: map['hubungan_dengan_siswa'],
      createdAt: DateTime.parse(
        map['created_at'] ?? DateTime.now().toIso8601String(),
      ),
      createdBy: map['created_by'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nama': nama,
      'email': email,
      'phone': phone,
      'address': address,
      'pekerjaan': pekerjaan,
      'hubungan_dengan_siswa': hubunganDenganSiswa,
      'created_at': createdAt.toIso8601String(),
      'created_by': createdBy,
    };
  }

  // Untuk relasi orangtua dengan siswa
  // This akan stored di junction table
}

class OrangtuaSiswaRelation {
  final String id;
  final String orangtuaId;
  final String siswaId;
  final DateTime createdAt;

  OrangtuaSiswaRelation({
    required this.id,
    required this.orangtuaId,
    required this.siswaId,
    required this.createdAt,
  });

  factory OrangtuaSiswaRelation.fromMap(Map<String, dynamic> map, String id) {
    return OrangtuaSiswaRelation(
      id: id,
      orangtuaId: map['orangtua_id'] ?? '',
      siswaId: map['siswa_id'] ?? '',
      createdAt: DateTime.parse(
        map['created_at'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'orangtua_id': orangtuaId,
      'siswa_id': siswaId,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

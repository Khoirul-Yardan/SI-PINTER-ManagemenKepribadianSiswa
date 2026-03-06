class AppUser {
  final String id;
  final String email;
  final String nama;
  final String role; // 'admin', 'guru', 'operator'
  final String? phone;
  final String currentTahunAjar; // Tahun ajar yang sedang aktif
  final DateTime createdAt;

  AppUser({
    required this.id,
    required this.email,
    required this.nama,
    required this.role,
    this.phone,
    this.currentTahunAjar = '2024/2025',
    required this.createdAt,
  });

  factory AppUser.fromMap(Map<String, dynamic> map, String id) {
    return AppUser(
      id: id,
      email: map['email'] ?? '',
      nama: map['nama'] ?? '',
      role: map['role'] ?? 'guru',
      phone: map['phone'],
      currentTahunAjar: map['current_tahun_ajar'] ?? '2024/2025',
      createdAt: DateTime.parse(map['created_at'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'nama': nama,
      'role': role,
      'phone': phone,
      'current_tahun_ajar': currentTahunAjar,
      'created_at': createdAt.toIso8601String(),
    };
  }

  bool get isAdmin => role == 'admin';
  bool get isGuru => role == 'guru';
  bool get isOperator => role == 'operator';
  bool get canBeriTindakan => role == 'guru' || role == 'admin';
}

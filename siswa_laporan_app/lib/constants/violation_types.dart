/// Data Tipe Pelanggaran dan Skor berdasarkan dokumen laporan kepribadian siswa

class ViolationScores {
  // kategori pelanggaran beserta contoh pelanggaran (tidak berpengaruh pada skor)
  static const Map<String, Map<String, dynamic>> violationCategories = {
    'I. ASPEK KEDISIPLINAN': {},
    'II. KEBERSIHAN & BERPAKAIAN': {},
    'III. KESEHATAN': {},
    'IV. TANGGUNG JAWAB': {},
    'V. SOPAN SANTUN': {},
    'VI. KEJUJURAN': {},
    'VII. HUBUNGAN SOSIAL': {},
    'VIII. KEAGAMAAN': {},
  }; // data bisa ditambah sesuai dokumen

  // Warna untuk setiap kategori pelanggaran
  static const Map<String, int> categoryColors = {
    'I. ASPEK KEDISIPLINAN': 0xFF2196F3,      // Biru
    'II. KEBERSIHAN & BERPAKAIAN': 0xFF009688, // Teal/Hijau
    'III. KESEHATAN': 0xFF4CAF50,             // Hijau
    'IV. TANGGUNG JAWAB': 0xFFFFC107,        // Amber
    'V. SOPAN SANTUN': 0xFF9C27B0,           // Ungu
    'VI. KEJUJURAN': 0xFFE91E63,             // Pink
    'VII. HUBUNGAN SOSIAL': 0xFFF44336,      // Merah
    'VIII. KEAGAMAAN': 0xFF673AB7,           // Deep Purple
  };

  // Map untuk kemudahan akses dengan nama yang jelas
  static const Map<String, int> allViolations = {
    // I. ASPEK KEDISIPLINAN
    'Terlambat mengikuti kegiatan belajar mengajar': 10,
    'Tidak masuk sekolah 5x tanpa surat keterangan dari orang tua': 25,
    'Tidak masuk sekolah karena sakit tetapi tanpa surat keterangan dari dokter': 5,
    'Terlambat mengikuti upacara bendera/apel senin': 10,
    'Meninggalkan kelas/sekolah saat KBM berlangsung tanpa seijin kepala sekolah atau petugas piket': 15,
    'Pulang sekolah sebelum waktunya': 15,
    'Tidak mengikuti upacara/bendera tanpa surat keterangan': 15,
    'Datang terlambat saat jam masuk sekolah': 5,
    'Keluar dari kelas saat jam pelajaran tanpa izin': 10,

    // II. KEBERSIHAN & BERPAKAIAN
    'Tidak memakai seragam sekolah dengan bersih, rapi dan lengkap dengan atributnya': 15,
    'Berambut gondrong untuk pria dan rambut tidak diatur rapi untuk perempuan': 15,
    'Membuang sampah tidak pada tempatnya': 10,
    'Tidak melaksanakan piket bersih': 10,
    'Mewarnai rambut/tidak sesuai ketentuan': 20,
    'Memelihara kuku panjang': 10,
    'Berhias dan memakai perhiasan yang berlebihan': 15,
    'Memakai asesoris perhiasan tidak sesuai ketentuan sekolah': 15,
    'Merusak dan mencoret-coreet sarana & prasarana sekolah': 15,
    'Memotong rambut tidak sesuai ketentuan sekolah': 10,
    'Memakai sepatu yang tidak sesuai aturan': 8,
    'Tidak mengenakan kaos kaki': 5,

    // III. KESEHATAN
    'Menggunakan baju atau celana secara tidak wajar saat olahraga': 10,
    'Membawa dan mengkonsumsi rokok/elektrik di lingkungan sekolah': 20,
    'Bertato': 50,
    'Tidak mengikuti aktivitas olahraga yang diselenggarakan sekolah': 10,
    'Menggunakan narkoba/obat-obatan terlarang': 100,
    'Minum minuman keras': 60,
    'Sakit/tidak fit namun tidak membawa surat keterangan': 5,
    'Tidak mengikuti pemeriksaan kesehatan': 8,

    // IV. TANGGUNG JAWAB
    'Tidak mengerjakan piket/tugas': 10,
    'Tidak mengumpulkan tugas sekolah tepat waktu': 10,
    'Menyalahgunakan uang sekolah': 40,
    'Meminjam dan mengambil dokumen tertulis tanpa izin': 30,
    'Tidak membawa buku pelajaran yang diwajibkan': 10,
    'Melalaikan tugas sebagai pengurus kelas/sekolah': 15,
    'Terlambat mengumpulkan laporan atau dokumen': 8,

    // V. SOPAN SANTUN
    'Mengendarai motor atau sepeda di zona terlarang': 10,
    'Berada/bermain di area parkir kendaraan kepala sekolah/guru/karyawan': 10,
    'Merusak atau melompati pagar sekolah': 15,
    'Menyujung/menghina guru atau karyawan': 10,
    'Tidak menghargai kepala sekolah/guru/karyawan': 30,
    'Mencemarkan nama baik warga sekolah': 30,
    'Berkata-kata kasar/kotor': 10,
    'Tidak bersalaman saat bertemu guru': 5,
    'Berbicara sendiri saat pelajaran dimulai': 5,

    // VI. KEJUJURAN
    'Berbohong pada kepala sekolah/guru/karyawan': 20,
    'Berbohong pada teman': 10,
    'Menyontek saat ulangan': 15,
    'Berbuat curang dalam kejuaraan sekolah': 10,
    'Meniru tanda tangan orang tua': 25,
    'Memberikan data palsu': 20,

    // VII. HUBUNGAN SOSIAL
    'Berkelahi pada kepala sekolah/guru/karyawan': 20,
    'Berkelahi dengan teman': 10,
    'Berkelahi di lingkungan sekolah': 10,
    'Melakukan pelecehan seksual': 40,
    'Mengancam atau mengancam melalui media': 15,
    'Pacaran di lingkungan sekolah': 25,
    'Melaksanakan perundungan baik fisik maupun non fisik': 30,
    'Cyberbullying/konten negatif di media sosial': 25,
    'Mem-bully atau memanggil nama panggilan yang tidak pantas': 15,
    'Membuat klik eksklusif/mengasingkan teman': 12,

    // VIII. KEAGAMAAN
    'Tidak mengikuti kegiatan lembaga keagamaan di sekolah': 10,
    'Tidak melaksanakan ibadah sesuai agama': 15,
    'Mengganggu kegiatan ibadah teman': 20,
    'Tidak menghormati kepercayaan/agama teman': 20,
  };

  // Kategori Konsekuensi
  static const Map<String, Map<String, dynamic>> consequenceCategories = {
    'Ringan': {
      'skor_min': 5,
      'skor_max': 40,
      'tindakan': [
        'Peringatan Lisan',
        'Peringatan Tertulis',
        'Pertemuan dengan Orang Tua',
        'Tugas Piket Tambahan',
        'Membersihkan Ruang/Area Sekolah',
        'Mengerjakan Tugas Khusus',
      ],
    },
    'Sedang': {
      'skor_min': 41,
      'skor_max': 99,
      'tindakan': [
        'Surat Peringatan dari Kepala Sekolah',
        'Skorsing 1-3 Hari',
        'Rapat dengan Orang Tua',
        'Program Bimbingan Khusus',
        'Penugasan Sosial Kemasyarakatan',
        'Pencabutan Hak Tertentu (Prestasi, Ekstrakurikuler)',
      ],
    },
    'Berat': {
      'skor_min': 100,
      'skor_max': 500,
      'tindakan': [
        'Dikembalikan kepada orang tua / wali murid',
        'Diberhentikan dari sekolah',
        'Dilaporkan kepada pihak berwenang',
      ],
    },
  };

  // Fungsi helper untuk mendapatkan kategori konsekuensi
  static String getConsequenceCategory(int totalScore) {
    if (totalScore >= 100) {
      return 'Berat';
    } else if (totalScore >= 41) {
      return 'Sedang';
    } else {
      return 'Ringan';
    }
  }

  // Fungsi helper untuk mendapatkan warna kategori
  static int getCategoryColor(String category) {
    return categoryColors[category] ?? 0xFF2196F3;
  }

  // Fungsi helper untuk mendapatkan kategori dari jenis pelanggaran
  static String? getCategoryFromViolationType(String violationType) {
    // Cari di semua kategori
    if (allViolations.containsKey(violationType)) {
      // Karena struktur berubah, cek dari allViolations
      return mapViolationToCategory(violationType);
    }
    return null;
  }

  // Helper untuk mapping pelanggaran ke kategori berdasarkan nama
  static String mapViolationToCategory(String violationType) {
    return _mapViolationToCategory(violationType);
  }

  // Helper Private untuk mapping pelanggaran ke kategori berdasarkan nama
  static String _mapViolationToCategory(String violationType) {
    final disciplineKeywords = ['terlambat', 'tidak masuk', 'upacara', 'kelas', 'pulang'];
    final cleanlinessKeywords = ['seragam', 'rambut', 'sampah', 'piket', 'kuku', 'perhiasan'];
    final healthKeywords = ['olahraga', 'rokok', 'tato', 'narkoba', 'minum'];
    final responsibilityKeywords = ['piket', 'tugas', 'uang', 'dokumen', 'buku', 'pengurus'];
    final moralKeywords = ['motor', 'pagar', 'hinaan', 'junjung', 'nama baik', 'kasar'];
    final honestyKeywords = ['bohong', 'sontek', 'curang', 'tanda tangan', 'palsu'];
    final socialKeywords = ['berkelahi', 'ancam', 'pacaran', 'bully', 'cyber'];
    final religionKeywords = ['keagamaan', 'ibadah', 'agama'];

    final lower = violationType.toLowerCase();
    
    if (disciplineKeywords.any((k) => lower.contains(k))) return 'I. ASPEK KEDISIPLINAN';
    if (cleanlinessKeywords.any((k) => lower.contains(k))) return 'II. KEBERSIHAN & BERPAKAIAN';
    if (healthKeywords.any((k) => lower.contains(k))) return 'III. KESEHATAN';
    if (responsibilityKeywords.any((k) => lower.contains(k))) return 'IV. TANGGUNG JAWAB';
    if (moralKeywords.any((k) => lower.contains(k))) return 'V. SOPAN SANTUN';
    if (honestyKeywords.any((k) => lower.contains(k))) return 'VI. KEJUJURAN';
    if (socialKeywords.any((k) => lower.contains(k))) return 'VII. HUBUNGAN SOSIAL';
    if (religionKeywords.any((k) => lower.contains(k))) return 'VIII. KEAGAMAAN';
    
    return 'I. ASPEK KEDISIPLINAN'; // default
  }

  // Fungsi helper untuk mendapatkan skor berdasarkan nama pelanggaran
  static int? getScoreByViolationType(String violationType) {
    return allViolations[violationType];
  }

  // Dapatkan semua kategori pelanggaran
  static List<String> getAllViolationCategories() {
    return violationCategories.keys.toList();
  }

  // Dapatkan semua pelanggaran dalam kategori
  static List<String> getViolationsByCategory(String category) {
    return violationCategories[category]?.keys.toList() ?? [];
  }

  // Dapatkan skor pelanggaran berdasarkan kategori dan nama
  static int? getViolationScore(String category, String violationName) {
    return (violationCategories[category]?[violationName] as int?);
  }
}

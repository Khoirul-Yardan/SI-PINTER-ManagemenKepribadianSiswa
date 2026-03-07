/// Data Tipe Pelanggaran dan Skor berdasarkan dokumen laporan kepribadian siswa
/// Diselaraskan dengan file "Data konsekuensi (1).pdf"
///
/// Digunakan untuk aplikasi pencatatan pelanggaran siswa.
/// Semua data (kategori, pelanggaran, skor) sesuai dengan dokumen asli.

class ViolationScores {
  // ===================== KATEGORI PELANGGARAN =====================
  // Urutan dan nama kategori persis seperti di dokumen (10 kategori)
  static const Map<String, Map<String, int>> violationCategories = {
    'I. ASPEK KEDISIPLINAN': {
      'Terlambat mengikuti kegiatan Belajar Mengajar': 10,
      'Tidak masuk sekolah 5x tanpa surat keterangan dari orang tua': 25,
      'Tidak masuk sekolah karena sakit lebih dari 2 hari berturut-turut tanpa surat keterangan dari dokter': 5,
      'Terlambat mengikuti upacara bendera / apel senin': 10,
      'Meninggalkan kelas / sekolah saat KBM berlangsung tanpa seijin Kepala Sekolah atau petugas yang ditunjuk': 15,
      'Pulang sekolah sebelum waktunya': 15,
      'Tidak mengikuti upacara / apel bendera tanpa surat keterangan': 15,
    },
    'II. KEBERSIHAN': {
      'Tidak memakai seragam sekolah dengan bersih, rapi dan lengkap dengan atributnya': 15,
      'Berambut gondrong untuk pria dan rambut tidak diatur rapi untuk perempuan': 15,
      'Membuang sampah tidak pada tempatnya': 10,
      'Tidak melaksanakan piket kelas': 10,
      'Mewarnai rambut': 20,
      'Memelihara kuku panjang': 10,
      'Berhias dan memakai perhiasan yang berlebihan': 15,
      'Memakai asesories perhiasan tidak pada tempatnya': 15,
      'Merusak dan mencoret-coret sarana & prasarana sekolah': 15,
      'Memotong rambut tidak sesuai ketentuan sekolah': 10,
    },
    'III. KESEHATAN': {
      'Menggantungkan baju atau celana sehabis melakukan olahraga didalam kelas': 10,
      'membawa dan mengkonsumsi rokok ( Elektrik maupun Rokok Biasa ) dilingkungan sekolah': 20,
      'Bertato': 50,
      'Tidak mengikuti aktivitas dalam bentuk olahraga atau bentuk aktivitas jasmani yang diselenggarakan sekolah': 10,
      // Pelanggaran berat (skor 100) dimasukkan dalam kategori ini sesuai dokumen
      'Pembawa / Pengedar / Pengguna / Mengkonsumsi obat-obatan terlarang / Narkoba': 100,
      'Pembawa / Pengguna / Pengedar minuman keras / arak': 100,
    },
    'IV. TANGGUNG JAWAB': {
      'Tidak mengerjakan piket / tugas': 10,
      'Tidak menggumpulkan tugas-tugas sekolah tepat waktu': 10,
      'Menyalahgunakan uang sekolah': 40,
      'Memalsu dan mengubah dokumen tertulis': 40,
      'Tidak membawa buku akhlak mulya dan kepribadian': 10,
    },
    'V. SOPAN SANTUN': {
      'Mengendarai motor / sepeda dibatas zona terlarang': 10,
      'Berada / Bermain-main diarea parkir kendaraan Kepala Sekolah / Guru / Karyawan / Siswa': 10,
      'Menerobos / melompat pagar': 15,
      'Menghidupkan alat komunikasi/HP saat KBM berlangsung tanpa kesepakatan / seijin dari guru': 20,
      'Tidur saat KBM berlangsung': 10,
      'Tidak menghargai Kepala Sekolah / Guru / karyawan': 30,
      'Mencemarkan nama baik warga sekolah': 30,
    },
    'VI. PERCAYA DIRI': {
      'Tidak mengerjakan tugas kelompok': 15,
      'Menang sendiri dalam kegiatan kelompok': 15,
      'Acuh tak acuh melaksanakan tugas kelompok': 15,
      'Berbuat curang dalam melaksanakan tugas kelompok': 15,
    },
    'VII. KOMPETITIF / KERJASAMA': {
      'Tidak mengerjakan tugas kelompok': 15,
      'Menang sendiri dalam kegiatan kelompok': 15,
      'Acuh tak acuh melaksanakan tugas kelompok': 15,
      'Berbuat curang dalam melaksanakan tugas kelompok': 15,
    },
    'VIII. HUBUNGAN SOSIAL': {
      'Berkelahi / main hakim sendiri': 40,
      'Menjadi pengurus / anggota anak nakal / geng': 40,
      'Mengompas barang / uang teman disekolah / diluar sekolah': 40,
      'Melakukan pelecehan seksual': 40,
      'Menghasut/menyebarkan fitnah yang didapat menimbulkan keresahan baik langsung maupun lewat sosial media': 40,
      'Pacaran di lingkungan sekolah': 15,
      'Melakukan perundungan baik fisik maupun non fisik': 25,
      // Pelanggaran berat (skor 100)
      'Mencuri / penggelapan / penipuan / pemerasan': 100,
      'Melakukan penganiayaan / penggeroyokan': 100,
      'Melakukan pembunuhan': 100,
      'Melakukan perjudian dengan uang': 100,
      'Melakukan Perzinaan / hamil / menghamili': 100,
      'Menikah': 100,
    },
    'IX. KEJUJURAN': {
      'Berbohong pada Kepala sekolah / Guru / Karyawan': 20,
      'Berbohong pada teman': 10,
      'Tidak menepati janji': 10,
      'Berbuat curang dalam kegiatan sekolah': 15,
      'Mengambil barang milik orang lain': 40,
    },
    'X. PELAKSANAAN IBADAH RITUAL': {
      'Tidak mengikuti kegiatan keagamaan di sekolah': 10,
    },
  };

  // ===================== WARNA KATEGORI =====================
  // Warna untuk setiap kategori (format ARGB hex)
  static const Map<String, int> categoryColors = {
    'I. ASPEK KEDISIPLINAN': 0xFF2196F3,      // Biru
    'II. KEBERSIHAN': 0xFF009688,             // Teal
    'III. KESEHATAN': 0xFF4CAF50,             // Hijau
    'IV. TANGGUNG JAWAB': 0xFFFFC107,          // Amber
    'V. SOPAN SANTUN': 0xFF9C27B0,             // Ungu
    'VI. PERCAYA DIRI': 0xFFCDDC39,            // Lime
    'VII. KOMPETITIF / KERJASAMA': 0xFF795548, // Brown
    'VIII. HUBUNGAN SOSIAL': 0xFFF44336,       // Merah
    'IX. KEJUJURAN': 0xFFE91E63,               // Pink
    'X. PELAKSANAAN IBADAH RITUAL': 0xFF673AB7, // Deep Purple
  };

  // ===================== KATEGORI KONSEKUENSI =====================
  // Pedoman pembimbingan dan pemberian konsekuensi (berdasarkan skor total)
  static const Map<String, Map<String, dynamic>> consequenceCategories = {
    'Ringan': {
      'skor_min': 5,
      'skor_max': 40,
      'tindakan': [
        'Peringatan secara lisan',
        'Pembinaan 1, 2, dan 3',
        'Pemanggilan Orang tua / wali murid',
        'Membuat surat kesepakatan bermaterial 10.000',
      ],
    },
    'Sedang': {
      'skor_min': 41,
      'skor_max': 99,
      'tindakan': [
        'Konsekuensi ringan',
        'Pembinaan 1, 2, dan 3',
        'Pemanggilan Orang tua / wali murid',
        'Membuat surat kesepakatan bermaterial 10.000',
        'Skorsing',
      ],
    },
    'Berat': {
      'skor_min': 100,
      'skor_max': 500, // tidak ada batas maks eksplisit, diasumsikan 500
      'tindakan': [
        'Dikembalikan pada orang tua / wali murid',
      ],
    },
  };

  // ===================== MAP ALL VIOLATIONS (FLAT) =====================
  // Untuk kemudahan akses, dibuat dari violationCategories
  static Map<String, int> get allViolations {
    Map<String, int> all = {};
    for (var category in violationCategories.values) {
      all.addAll(category);
    }
    return all;
  }

  // ===================== FUNGSI HELPER =====================

  /// Mendapatkan kategori konsekuensi berdasarkan total skor
  static String getConsequenceCategory(int totalScore) {
    if (totalScore >= 100) {
      return 'Berat';
    } else if (totalScore >= 41) {
      return 'Sedang';
    } else {
      return 'Ringan';
    }
  }

  /// Mendapatkan warna untuk suatu kategori pelanggaran
  static int getCategoryColor(String category) {
    return categoryColors[category] ?? 0xFF2196F3; // default biru
  }

  /// Mendapatkan daftar semua kategori pelanggaran (urut sesuai dokumen)
  static List<String> getAllViolationCategories() {
    return violationCategories.keys.toList();
  }

  /// Mendapatkan daftar semua pelanggaran dalam satu kategori
  static List<String> getViolationsByCategory(String category) {
    return violationCategories[category]?.keys.toList() ?? [];
  }

  /// Mendapatkan skor untuk suatu pelanggaran berdasarkan nama persis
  static int? getScoreByViolationType(String violationName) {
    return allViolations[violationName];
  }

  /// Mendapatkan kategori dari suatu pelanggaran berdasarkan nama
  static String? getCategoryFromViolationType(String violationName) {
    for (var entry in violationCategories.entries) {
      if (entry.value.containsKey(violationName)) {
        return entry.key;
      }
    }
    return null;
  }

  /// Mendapatkan semua pelanggaran dalam bentuk Map flat (nama -> skor)
  static Map<String, int> getAllViolationsMap() {
    return allViolations;
  }

  /// Mendapatkan tindakan konsekuensi berdasarkan kategori dan total skor
  static List<String> getConsequenceActions(String category, int totalScore) {
    return consequenceCategories[category]?['tindakan'] as List<String>? ?? [];
  }

  // ===================== MAPPING BERDASARKAN KEYWORD (untuk pencarian fleksibel) =====================
  // Fungsi ini memetakan teks pelanggaran ke kategori berdasarkan kata kunci,
  // berguna jika input tidak persis dengan nama di database.
  static String mapViolationToCategory(String violationType) {
    return _mapViolationToCategory(violationType);
  }

  static String _mapViolationToCategory(String violationType) {
    final lower = violationType.toLowerCase();

    // Kata kunci untuk setiap kategori (berdasarkan PDF)
    if (_containsAny(lower, ['terlambat', 'tidak masuk', 'upacara', 'kelas', 'pulang'])) 
      return 'I. ASPEK KEDISIPLINAN';
    if (_containsAny(lower, ['seragam', 'rambut', 'sampah', 'piket', 'kuku', 'perhiasan', 'asesoris', 'mewarnai', 'memotong', 'coret']))
      return 'II. KEBERSIHAN';
    if (_containsAny(lower, ['olahraga', 'baju', 'rokok', 'tato', 'narkoba', 'obat', 'minuman keras', 'arak']))
      return 'III. KESEHATAN';
    if (_containsAny(lower, ['piket', 'tugas', 'uang', 'dokumen', 'buku', 'akhlak', 'memalsu']))
      return 'IV. TANGGUNG JAWAB';
    if (_containsAny(lower, ['motor', 'sepeda', 'parkir', 'pagar', 'hp', 'tidur', 'menghargai', 'nama baik']))
      return 'V. SOPAN SANTUN';
    if (_containsAny(lower, ['tugas kelompok', 'menang sendiri', 'acuh', 'curang']))
      return 'VI. PERCAYA DIRI'; // atau bisa juga VII, tapi kita pilih yang pertama
    if (_containsAny(lower, ['kerjasama', 'kompetitif']))
      return 'VII. KOMPETITIF / KERJASAMA';
    if (_containsAny(lower, ['berkelahi', 'main hakim', 'geng', 'mengompas', 'pelecehan', 'fitnah', 'pacaran', 'perundungan', 'curi', 'penggelapan', 'penipuan', 'penganiayaan', 'pembunuhan', 'judi', 'zina', 'hamil', 'menikah']))
      return 'VIII. HUBUNGAN SOSIAL';
    if (_containsAny(lower, ['bohong', 'teman', 'janji', 'curang', 'mengambil', 'barang']))
      return 'IX. KEJUJURAN';
    if (_containsAny(lower, ['keagamaan', 'ibadah']))
      return 'X. PELAKSANAAN IBADAH RITUAL';

    return 'I. ASPEK KEDISIPLINAN'; // default
  }

  static bool _containsAny(String text, List<String> keywords) {
    return keywords.any((k) => text.contains(k));
  }
}
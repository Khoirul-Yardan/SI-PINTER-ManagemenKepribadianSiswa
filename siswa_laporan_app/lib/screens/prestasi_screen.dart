import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/prestasi_model.dart';
import '../providers/auth_provider.dart';
import '../services/supabase_service.dart';

class PrestasiScreen extends StatefulWidget {
  const PrestasiScreen({super.key});

  @override
  State<PrestasiScreen> createState() => _PrestasiScreenState();
}

class _PrestasiScreenState extends State<PrestasiScreen> {
  late Future<List<dynamic>> _prestasiData;
  final dateFormat = DateFormat('dd MMM yyyy', 'id_ID');

  @override
  void initState() {
    super.initState();
    _loadPrestasi();
  }

  void _loadPrestasi() {
    final authProvider = context.read<AuthProvider>();
    setState(() {
      _prestasiData = _fetchPrestasiData(authProvider.currentTahunAjar);
    });
  }

  Future<List<dynamic>> _fetchPrestasiData(String tahun) async {
    try {
      final prestasi = await SupabaseService.getPrestasiByYear(tahun);
      return prestasi;
    } catch (e) {
      print('❌ Error loading prestasi: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    // Hanya wali kelas yang bisa menambah prestasi
    final canAddPrestasi = authProvider.currentUser != null &&
        (authProvider.currentUser!.isOperator || authProvider.isWaliKelas);

    return Stack(
      children: [
        FutureBuilder<List<dynamic>>(
          future: _prestasiData,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Text('Error: ${snapshot.error}'),
              );
            }

            final prestasiList = (snapshot.data as List?) ?? [];

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade100,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.emoji_events,
                                  color: Colors.amber,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Manajemen Prestasi Siswa',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      'Tahun Pelajaran: ${authProvider.currentTahunAjar}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.info_outline, color: Colors.blue.shade700, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Catat prestasi siswa untuk motivasi dan evaluasi akademik',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.blue.shade700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Statistics
                  _buildStatistics(prestasiList),
                  const SizedBox(height: 16),
                  // Prestasi List
                  Text(
                    'Daftar Prestasi (${prestasiList.length})',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  prestasiList.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.emoji_events_outlined,
                                  size: 48,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Belum ada prestasi terdaftar',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: prestasiList.length,
                          itemBuilder: (context, index) {
                            final prestasi = prestasiList[index];
                            return _buildPrestasiCard(prestasi);
                          },
                        ),
                ],
              ),
            );
          },
        ),
        // Tombol tambah prestasi (hanya untuk wali kelas)
        if (canAddPrestasi)
          Positioned(
            bottom: 16,
            right: 16,
            child: FloatingActionButton(
              onPressed: showAddPrestasiDialog,
              backgroundColor: Colors.amber,
              child: const Icon(Icons.add),
            ),
          ),
      ],
    );
  }

  Widget _buildStatistics(List<dynamic> prestasiList) {
    final tingkats = <String, int>{};
    for (var prestasi in prestasiList) {
      final tingkat = prestasi['tingkat_prestasi'] ?? 'Lainnya';
      tingkats[tingkat] = (tingkats[tingkat] ?? 0) + 1;
    }

    return Row(
      children: [
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${prestasiList.length}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber,
                    ),
                  ),
                  const Text(
                    'Total Prestasi',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${tingkats['tingkat kabupaten'] ?? 0}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                  const Text(
                    'Tingkat Kabupaten',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${tingkats['tingkat provinsi'] ?? 0}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.purple,
                    ),
                  ),
                  const Text(
                    'Tingkat Provinsi',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPrestasiCard(dynamic prestasi) {
    final String tingkat = prestasi['tingkat_prestasi'] ?? 'Lainnya';
    final String namaPrestasi = prestasi['nama_prestasi'] ?? 'Prestasi';
    final String deskripsi = prestasi['deskripsi'] ?? '';
    final String namaGuru = prestasi['guru']?['nama'] ?? 'Guru';
    final String namaSiswa = prestasi['siswa']?['nama_lengkap'] ?? 'Siswa';
    final DateTime tanggal = DateTime.parse(prestasi['tanggal_prestasi'] ?? DateTime.now().toIso8601String());
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final isWaliKelas = authProvider.selectedRole == 'wali_kelas';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _getTingkatColor(tingkat).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.emoji_events,
                    color: _getTingkatColor(tingkat),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        namaPrestasi,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Siswa: $namaSiswa',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _getTingkatColor(tingkat).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          tingkat.toUpperCase(),
                          style: TextStyle(
                            color: _getTingkatColor(tingkat),
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (isWaliKelas)
                  PopupMenuButton(
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        child: const Text('Edit'),
                        onTap: () => _showEditPrestasiDialog(prestasi),
                      ),
                      PopupMenuItem(
                        child: const Text('Hapus'),
                        onTap: () => _deletePrestasi(prestasi['id']),
                      ),
                    ],
                  ),
              ],
            ),
            if (deskripsi.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                deskripsi,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  dateFormat.format(tanggal),
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade600,
                  ),
                ),
                Text(
                  'Oleh: $namaGuru',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getTingkatColor(String tingkat) {
    switch (tingkat.toLowerCase()) {
      case 'tingkat sekolah':
        return Colors.green;
      case 'tingkat kabupaten':
        return Colors.blue;
      case 'tingkat provinsi':
        return Colors.purple;
      case 'tingkat nasional':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  void _showEditPrestasiDialog(dynamic prestasi) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Prestasi'),
        content: const Text('Fitur edit prestasi akan segera tersedia'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _deletePrestasi(String prestasiId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Prestasi?'),
        content: const Text('Prestasi yang dihapus tidak dapat dikembalikan'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await SupabaseService.deletePrestasi(prestasiId);
              if (success && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Prestasi berhasil dihapus')),
                );
                _loadPrestasi();
              }
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void showAddPrestasiDialog() {
    showDialog(
      context: context,
      builder: (context) => AddPrestasiDialog(
        onPrestasiAdded: _loadPrestasi,
      ),
    );
  }
}

class AddPrestasiDialog extends StatefulWidget {
  final VoidCallback onPrestasiAdded;

  const AddPrestasiDialog({required this.onPrestasiAdded});

  @override
  State<AddPrestasiDialog> createState() => _AddPrestasiDialogState();
}

class _AddPrestasiDialogState extends State<AddPrestasiDialog> {
  late TextEditingController _nisnController;
  late TextEditingController _namaPrestasiController;
  late TextEditingController _deskripsiController;
  late TextEditingController _hasilPrestasiController;
  
  dynamic _selectedStudent;
  List<dynamic> _studentSearchResults = [];
  DateTime _selectedDate = DateTime.now();
  String _selectedTingkat = 'tingkat sekolah';
  bool _isSearching = false;
  bool _isSubmitting = false;

  final List<String> _tingkatOptions = [
    'tingkat sekolah',
    'tingkat kabupaten',
    'tingkat provinsi',
    'tingkat nasional'
  ];

  @override
  void initState() {
    super.initState();
    _nisnController = TextEditingController();
    _namaPrestasiController = TextEditingController();
    _deskripsiController = TextEditingController();
    _hasilPrestasiController = TextEditingController();
  }

  @override
  void dispose() {
    _nisnController.dispose();
    _namaPrestasiController.dispose();
    _deskripsiController.dispose();
    _hasilPrestasiController.dispose();
    super.dispose();
  }

  Future<void> _searchStudent(String query) async {
    if (query.isEmpty) {
      setState(() {
        _studentSearchResults = [];
        _selectedStudent = null;
      });
      return;
    }

    setState(() => _isSearching = true);
    try {
      // Gunakan searchStudents yang sudah ada (mencari di nisn dan nama_lengkap)
      final students = await SupabaseService.searchStudents(query);
      print('🔍 [Prestasi] Search query "$query" returned ${students.length} results');
      for (var s in students) {
        print('   - ${s.namaLengkap} (${s.nisn})');
      }

      setState(() {
        _studentSearchResults = students;
      });
    } catch (e) {
      print('❌ [Prestasi] Error searching students: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error mencari siswa')),
        );
      }
    } finally {
      setState(() => _isSearching = false);
    }
  }

  Future<void> _submitPrestasi() async {
    if (_selectedStudent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih siswa terlebih dahulu')),
      );
      return;
    }

    if (_namaPrestasiController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama prestasi tidak boleh kosong')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final authProvider = context.read<AuthProvider>();
      final success = await SupabaseService.addPrestasi(
        siswaId: _selectedStudent.id,
        guruId: authProvider.currentUser?.id ?? '',
        namaPrestasi: _namaPrestasiController.text,
        deskripsi: _deskripsiController.text,
        tanggalPrestasi: _selectedDate,
        tingkatPrestasi: _selectedTingkat,
        hasilPrestasi: _hasilPrestasiController.text.isEmpty ? null : _hasilPrestasiController.text,
        tahunPelajaran: authProvider.currentTahunAjar,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Prestasi berhasil ditambahkan')),
        );
        widget.onPrestasiAdded();
        Navigator.pop(context);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menambahkan prestasi')),
        );
      }
    } catch (e) {
      print('❌ Error adding prestasi: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM yyyy', 'id_ID');

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.amber.shade100,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.emoji_events, color: Colors.amber.shade700, size: 24),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Tambah Prestasi Siswa',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Search Student by NISN or Name
                  const Text(
                    'Cari Siswa (NISN atau Nama)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nisnController,
                    onChanged: _searchStudent,
                    decoration: InputDecoration(
                      hintText: 'Masukkan NISN atau nama siswa...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _isSearching
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: Padding(
                                padding: EdgeInsets.all(12),
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Student Search Results
                  if (_studentSearchResults.isNotEmpty)
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: _studentSearchResults.length,
                        itemBuilder: (context, index) {
                          final student = _studentSearchResults[index];
                          final isSelected = _selectedStudent?.id == student.id;
                          return InkWell(
                            onTap: () {
                              setState(() {
                                _selectedStudent = student;
                                _nisnController.text = student.nisn;
                                _studentSearchResults = [];
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.blue.shade50 : null,
                                border: index > 0
                                    ? Border(top: BorderSide(color: Colors.grey.shade200))
                                    : null,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (isSelected)
                                        const Icon(Icons.check_circle, color: Colors.blue, size: 16)
                                      else
                                        const Icon(Icons.circle_outlined, size: 16),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              student.namaLengkap,
                                              style: const TextStyle(fontWeight: FontWeight.bold),
                                            ),
                                            Text(
                                              'NISN: ${student.nisn} • Kelas: ${student.kelas}',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                  // Selected Student Info
                  if (_selectedStudent != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green.shade700),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _selectedStudent.namaLengkap,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                Text(
                                  'NISN: ${_selectedStudent.nisn}',
                                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Prestasi Name
                  const Text(
                    'Nama Prestasi',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _namaPrestasiController,
                    decoration: InputDecoration(
                      hintText: 'Contoh: Juara 1 Lomba Sains',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Description
                  const Text(
                    'Keterangan/Deskripsi',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _deskripsiController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Jelaskan detail prestasi...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Date
                  const Text(
                    'Tanggal Prestasi',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setState(() => _selectedDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today, size: 20),
                          const SizedBox(width: 8),
                          Text(dateFormat.format(_selectedDate)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Tingkat Prestasi
                  const Text(
                    'Tingkat Prestasi',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _selectedTingkat,
                    items: _tingkatOptions.map((String option) {
                      return DropdownMenuItem(
                        value: option,
                        child: Text(option),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedTingkat = value);
                      }
                    },
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Hasil Prestasi (optional)
                  const Text(
                    'Hasil/Penghargaan (Opsional)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _hasilPrestasiController,
                    decoration: InputDecoration(
                      hintText: 'Contoh: Sertifikat, Medali, dll',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ),
            // Footer
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _isSubmitting ? null : _submitPrestasi,
                    icon: _isSubmitting
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.check),
                    label: Text(_isSubmitting ? 'Menyimpan...' : 'Simpan'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
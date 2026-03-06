import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/student_model.dart';
import '../constants/violation_types.dart';
import '../providers/auth_provider.dart';
import '../providers/violation_provider.dart';
import '../utils/debounce.dart';
import '../utils/search_helper.dart';

class InputViolationScreen extends StatefulWidget {
  const InputViolationScreen({super.key});

  @override
  State<InputViolationScreen> createState() => _InputViolationScreenState();
}

class _InputViolationScreenState extends State<InputViolationScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nisController;
  late TextEditingController _namaController;
  late TextEditingController _kelasController;
  late TextEditingController _deskripsiController;

  String? _selectedJenisPerlanggaran;
  int _selectedSkor = 0;
  DateTime? _selectedDate;
  late Debouncer _debouncer;
  Student? _selectedStudent;
  bool _nisFromBarcode = false;  // 🔍 Track if NIS was scanned from barcode

  List<Student> _searchResults = [];
  bool _isSearching = false;
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    _nisController = TextEditingController();
    _namaController = TextEditingController();
    _kelasController = TextEditingController();
    _deskripsiController = TextEditingController();
    _selectedDate = DateTime.now();
    _debouncer = Debouncer(milliseconds: 300);
    
    // 🔍 Handle pre-filled NIS from barcode scanner or other sources
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final Map<String, dynamic>? args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      if (args != null && args.containsKey('nisPreFilled')) {
        final nisPreFilled = args['nisPreFilled'] as String;
        print('📱 [InputViolationScreen] NIS pre-filled dari barcode: $nisPreFilled');
        setState(() {
          _nisFromBarcode = true;
        });
        _nisController.text = nisPreFilled;
        // Auto-trigger NIS search
        _onNisChanged(nisPreFilled);
      }
    });
  }

  @override
  void dispose() {
    _nisController.dispose();
    _namaController.dispose();
    _kelasController.dispose();
    _deskripsiController.dispose();
    _debouncer.dispose();
    super.dispose();
  }

  void _onNisChanged(String value) {
    _debouncer.run(() async {
      if (value.isEmpty) {
        setState(() {
          _searchResults = [];
          _showSuggestions = false;
          _namaController.clear();
          _kelasController.clear();
        });
        return;
      }

      setState(() {
        _isSearching = true;
        _showSuggestions = true;
      });

      try {
        final results = await searchStudents(value);
        if (mounted) {
          setState(() {
            _searchResults = results;
            _isSearching = false;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isSearching = false;
            _searchResults = [];
          });
        }
      }
    });
  }

  void _selectStudent(Student student) {
    _nisController.text = student.nisn;
    _namaController.text = student.namaLengkap;
    _kelasController.text = student.kelas;
    setState(() {
      _selectedStudent = student;
      _showSuggestions = false;
      _searchResults = [];
    });
  }

  void _selectDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (pickedDate != null) {
      setState(() {
        _selectedDate = pickedDate;
      });
    }
  }

  void _submitForm() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedJenisPerlanggaran == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pilih jenis pelanggaran')),
        );
        return;
      }

      if (_selectedStudent == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pilih siswa dari autocomplete')),
        );
        return;
      }

      final authProvider = context.read<AuthProvider>();
      final violationProvider = context.read<ViolationProvider>();

      final guruId = authProvider.currentUser?.id;
      if (guruId == null || guruId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('❌ ID Guru tidak ditemukan, login ulang')),
        );
        return;
      }

      // Gunakan provider untuk menambah pelanggaran (akan otomatis reload data)
      final success = await violationProvider.addViolation(
        studentId: _selectedStudent!.id,
        jenisPerlanggaran: _selectedJenisPerlanggaran!,
        skorPerlanggaran: _selectedSkor,
        deskripsi: _deskripsiController.text.trim(),
        tanggalPerlanggaran: _selectedDate ?? DateTime.now(),
        guruInputId: guruId,
      );

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Pelanggaran berhasil ditambahkan!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
        // Panggil loadData lagi untuk memastikan provider benar-benar segar
        final authProvider = context.read<AuthProvider>();
        await violationProvider.loadData(tahunPelajaran: authProvider.currentTahunAjar);
        if (mounted) Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✗ Gagal menambahkan pelanggaran'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Input Pelanggaran'),
        backgroundColor: Colors.blue.shade700,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        // 🔥 Add padding at bottom to prevent button from being hidden by navigation
        padding: const EdgeInsets.only(
          left: 16.0,
          right: 16.0,
          top: 16.0,
          bottom: 20.0, // Reduced from 100 since button is floating
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info Banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade300),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue.shade700),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Fitur Input Pelanggaran',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Semua guru dapat melaporkan pelanggaran siswa',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Data Siswa',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'NIS Siswa',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (_nisFromBarcode)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.shade100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.qr_code_2, size: 14, color: Colors.green.shade700),
                              const SizedBox(width: 4),
                              Text(
                                'Dari Barcode',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.green.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nisController,
                    decoration: InputDecoration(
                      labelText: 'NIS Siswa',
                      prefixIcon: const Icon(Icons.person_outline),
                      suffixIcon: _isSearching
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: Padding(
                                padding: EdgeInsets.all(12.0),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'NIS tidak boleh kosong';
                      }
                      return null;
                    },
                    onChanged: _onNisChanged,
                  ),
                  // Suggestions dropdown
                  if (_showSuggestions && _searchResults.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.white,
                        ),
                        constraints: const BoxConstraints(
                          maxHeight: 200,
                        ),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: _searchResults.length,
                          itemBuilder: (context, index) {
                            final student = _searchResults[index];
                            return ListTile(
                              title: Text(student.namaLengkap),
                              subtitle: Text('${student.nisn} • ${student.kelas}'),
                              onTap: () => _selectStudent(student),
                              dense: true,
                            );
                          },
                        ),
                      ),
                    ),
                  if (_showSuggestions &&
                      _searchResults.isEmpty &&
                      !_isSearching &&
                      _nisController.text.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Siswa tidak ditemukan',
                        style: TextStyle(
                          color: Colors.orange.shade700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _namaController,
                decoration: InputDecoration(
                  labelText: 'Nama Siswa',
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                readOnly: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Nama tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _kelasController,
                decoration: InputDecoration(
                  labelText: 'Kelas Siswa (opsional)',
                  prefixIcon: const Icon(Icons.class_),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  hintText: 'Isi jika pelanggaran terjadi di luar kelas atau sulit mencari pelanggar',
                ),
                // tidak wajib karena mungkin pelanggar tidak teridentifikasi dengan kelas
                validator: (value) {
                  return null;
                },
              ),
              const SizedBox(height: 24),
              Text(
                'Data Pelanggaran',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Jenis Pelanggaran',
                  prefixIcon: const Icon(Icons.warning),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                items: ViolationScores.allViolations.keys
                    .map((type) {
                      final category = ViolationScores.mapViolationToCategory(type);
                      final categoryColor = Color(ViolationScores.getCategoryColor(category));
                      final score = ViolationScores.getScoreByViolationType(type) ?? 0;

                      return DropdownMenuItem(
                        value: type,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                          decoration: BoxDecoration(
                            color: categoryColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: categoryColor.withOpacity(0.3),
                              width: 0.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 4,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: categoryColor,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  type,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade800,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: categoryColor,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  score.toString(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    })
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedJenisPerlanggaran = value;
                    _selectedSkor =
                        ViolationScores.getScoreByViolationType(value!) ?? 0;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Pilih jenis pelanggaran';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              // Info Box dengan Skor dan Kategori
              if (_selectedSkor > 0) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _selectedSkor >= 100
                          ? Colors.red
                          : _selectedSkor >= 41
                              ? Colors.orange
                              : Colors.green,
                      width: 2,
                    ),
                    color: (_selectedSkor >= 100
                            ? Colors.red
                            : _selectedSkor >= 41
                                ? Colors.orange
                                : Colors.green)
                        .withOpacity(0.08),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Skor Pelanggaran',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _selectedSkor >= 100
                                  ? Colors.red
                                  : _selectedSkor >= 41
                                      ? Colors.orange
                                      : Colors.green,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _selectedSkor.toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Kategori Konsekuensi',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _selectedSkor >= 100
                                  ? Colors.red
                                  : _selectedSkor >= 41
                                      ? Colors.orange
                                      : Colors.green,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              ViolationScores.getConsequenceCategory(
                                  _selectedSkor),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Kategori Pelanggaran Indicator
                      if (_selectedJenisPerlanggaran != null) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Jenis Kategori',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Color(ViolationScores.getCategoryColor(
                                    ViolationScores.mapViolationToCategory(_selectedJenisPerlanggaran!))),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    ViolationScores.mapViolationToCategory(
                                        _selectedJenisPerlanggaran!),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Text(
                    'Pilih jenis pelanggaran untuk melihat skor',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _selectDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Tanggal Pelanggaran',
                    prefixIcon: const Icon(Icons.calendar_today),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    '${_selectedDate?.day ?? '-'}/${_selectedDate?.month ?? '-'}/${_selectedDate?.year ?? '-'}',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _deskripsiController,
                decoration: InputDecoration(
                  labelText: 'Deskripsi Pelanggaran (Opsional)',
                  prefixIcon: const Icon(Icons.description),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  hintText: 'Jelaskan detail pelanggaran yang terjadi',
                ),
                maxLines: 3,
                validator: (value) {
                  // [FIX] Deskripsi sekarang opsional - tidak ada validasi
                  return null;
                },
              ),
              const SizedBox(height: 8), // Reduced from 24 since button is now floating
            ],
          ),
        ),
      ),
      // [FIX] Add floating action button to prevent hiding by device navigation bar
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _submitForm,
        backgroundColor: Colors.green.shade600,
        icon: const Icon(Icons.check),
        label: const Text('SIMPAN'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
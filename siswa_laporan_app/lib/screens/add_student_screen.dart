import 'package:flutter/material.dart';
import '../models/kelas_model.dart';
import '../services/supabase_service.dart';

class AddStudentScreen extends StatefulWidget {
  final String tahunPelajaran;

  const AddStudentScreen({
    Key? key,
    required this.tahunPelajaran,
  }) : super(key: key);

  @override
  State<AddStudentScreen> createState() => _AddStudentScreenState();
}

class _AddStudentScreenState extends State<AddStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nisController = TextEditingController();
  final _namaLengkapController = TextEditingController();
  final _alamatController = TextEditingController();
  final _namaWaliController = TextEditingController();
  final _noTeleponWaliController = TextEditingController();

  String? _selectedKelas;
  String? _selectedJenisKelamin;
  DateTime? _selectedTanggalLahir;
  List<Kelas> _kelasList = [];
  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadKelas();
  }

  Future<void> _loadKelas() async {
    setState(() => _isLoading = true);
    try {
      final kelas = await SupabaseService.getAllKelas();
      setState(() {
        _kelasList = kelas;
        if (_kelasList.isNotEmpty) {
          _selectedKelas = _kelasList.first.id;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error memuat kelas: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _selectTanggalLahir() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (pickedDate != null && mounted) {
      setState(() => _selectedTanggalLahir = pickedDate);
    }
  }

  Future<void> _saveStudent() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedKelas == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih kelas terlebih dahulu')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final kelasData = _kelasList.firstWhere((k) => k.id == _selectedKelas);
      
      final result = await SupabaseService.insertStudent(
        nisn: _nisController.text.trim(),
        namaLengkap: _namaLengkapController.text.trim(),
        jenisKelamin: _selectedJenisKelamin,
        kelas: kelasData.namaKelas,
        tahunPelajaran: widget.tahunPelajaran,
        tanggalLahir: _selectedTanggalLahir,
        alamat: _alamatController.text.isEmpty ? null : _alamatController.text.trim(),
        namaWali: _namaWaliController.text.isEmpty ? null : _namaWaliController.text.trim(),
        noTeleponWali: _noTeleponWaliController.text.isEmpty ? null : _noTeleponWaliController.text.trim(),
      );

      setState(() => _isSaving = false);

      if (result && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Siswa berhasil ditambahkan!'),
            backgroundColor: Colors.green,
          ),
        );
        _clearForm();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ Gagal menambahkan siswa'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _clearForm() {
    _nisController.clear();
    _namaLengkapController.clear();
    _alamatController.clear();
    _namaWaliController.clear();
    _noTeleponWaliController.clear();
    setState(() {
      _selectedJenisKelamin = null;
      _selectedTanggalLahir = null;
    });
  }

  @override
  void dispose() {
    _nisController.dispose();
    _namaLengkapController.dispose();
    _alamatController.dispose();
    _namaWaliController.dispose();
    _noTeleponWaliController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Siswa'),
        backgroundColor: Colors.blue.shade800,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Info Section
                    Card(
                      color: Colors.blue.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '📝 Data Siswa Baru',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tahun Ajar: ${widget.tahunPelajaran}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- IDENTITAS SISWA ---
                    Text(
                      '👤 Identitas Siswa',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                          ),
                    ),
                    const SizedBox(height: 12),

                    // NIS (Primary)
                    TextFormField(
                      controller: _nisController,
                      decoration: InputDecoration(
                        labelText: 'NIS (Nomor Induk Siswa) *',
                        hintText: 'Cth: 001234',
                        prefixIcon: const Icon(Icons.badge),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      validator: (value) {
                        if (value?.isEmpty ?? true) {
                          return 'NIS wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Nama Lengkap
                    TextFormField(
                      controller: _namaLengkapController,
                      decoration: InputDecoration(
                        labelText: 'Nama Lengkap *',
                        hintText: 'Cth: Budi Santoso',
                        prefixIcon: const Icon(Icons.person),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      validator: (value) {
                        if (value?.isEmpty ?? true) {
                          return 'Nama lengkap wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Kelas (Dropdown)
                    DropdownButtonFormField<String?>(
                      isExpanded: true,
                      value: _selectedKelas,
                      decoration: InputDecoration(
                        labelText: 'Kelas *',
                        prefixIcon: const Icon(Icons.class_),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      items: _kelasList.isEmpty
                          ? [
                              const DropdownMenuItem(
                                value: null,
                                child: Text('Belum ada kelas'),
                              )
                            ]
                          : _kelasList.map((kelas) {
                              return DropdownMenuItem(
                                value: kelas.id,
                                child: Text(kelas.namaKelas),
                              );
                            }).toList(),
                      onChanged: (value) {
                        setState(() => _selectedKelas = value);
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Kelas wajib dipilih';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Jenis Kelamin
                    DropdownButtonFormField<String?>(
                      isExpanded: true,
                      value: _selectedJenisKelamin,
                      decoration: InputDecoration(
                        labelText: 'Jenis Kelamin',
                        prefixIcon: const Icon(Icons.wc),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Laki-laki',
                          child: Text('Laki-laki'),
                        ),
                        DropdownMenuItem(
                          value: 'Perempuan',
                          child: Text('Perempuan'),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() => _selectedJenisKelamin = value);
                      },
                    ),
                    const SizedBox(height: 16),

                    // Tanggal Lahir
                    TextFormField(
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: 'Tanggal Lahir',
                        hintText: 'Pilih tanggal',
                        prefixIcon: const Icon(Icons.calendar_today),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onTap: _selectTanggalLahir,
                      controller: TextEditingController(
                        text: _selectedTanggalLahir != null
                            ? '${_selectedTanggalLahir!.day}/${_selectedTanggalLahir!.month}/${_selectedTanggalLahir!.year}'
                            : '',
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Alamat
                    TextFormField(
                      controller: _alamatController,
                      decoration: InputDecoration(
                        labelText: 'Alamat',
                        hintText: 'Cth: Jl. Merdeka No. 123',
                        prefixIcon: const Icon(Icons.home),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 24),

                    // --- DATA WALI ---
                    Text(
                      '👨‍👩‍👧 Data Wali',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade700,
                          ),
                    ),
                    const SizedBox(height: 12),

                    // Nama Wali
                    TextFormField(
                      controller: _namaWaliController,
                      decoration: InputDecoration(
                        labelText: 'Nama Wali',
                        hintText: 'Cth: Bapak Santoso',
                        prefixIcon: const Icon(Icons.person_3),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // No Telepon Wali
                    TextFormField(
                      controller: _noTeleponWaliController,
                      decoration: InputDecoration(
                        labelText: 'No Telepon Wali',
                        hintText: 'Cth: 08123456789',
                        prefixIcon: const Icon(Icons.phone),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 32),

                    // Buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isSaving ? null : _clearForm,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            icon: const Icon(Icons.clear),
                            label: const Text('Bersihkan'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isSaving ? null : _saveStudent,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : const Icon(Icons.save),
                            label: const Text('Simpan Siswa'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
    );
  }
}

// lib/screens/action_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/violation_model.dart';
import '../providers/auth_provider.dart';
import '../providers/violation_provider.dart';

class ActionScreen extends StatefulWidget {
  final String violationId;
  final Violation violation;
  final String studentName;

  const ActionScreen({
    super.key,
    required this.violationId,
    required this.violation,
    required this.studentName,
  });

  @override
  State<ActionScreen> createState() => _ActionScreenState();
}

class _ActionScreenState extends State<ActionScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _jenisTindakanController;
  late TextEditingController _deskripsiController;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _jenisTindakanController = TextEditingController();
    _deskripsiController = TextEditingController();
    _selectedDate = DateTime.now();
  }

  @override
  void dispose() {
    _jenisTindakanController.dispose();
    _deskripsiController.dispose();
    super.dispose();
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

  void _submitAction() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = context.read<AuthProvider>();
      final violationProvider = context.read<ViolationProvider>();

      final success = await violationProvider.addAction(
        violationId: widget.violationId,
        jenisTindakan: _jenisTindakanController.text.trim(),
        deskripsi: _deskripsiController.text.trim(),
        tanggalTindakan: _selectedDate ?? DateTime.now(),
        guruBkId: authProvider.currentUser?.id ?? '',
      );

      if (!mounted) return;

      if (success) {
        // 🔥 Setelah addAction berhasil, status akan otomatis 'selesai'
        // karena kita sudah set di addAction (lihat provider)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Tindakan berhasil dicatat!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );

        // Reload provider data untuk update UI
        final authProvider = context.read<AuthProvider>();
        await violationProvider.loadData(tahunPelajaran: authProvider.currentTahunAjar);

        // 🔥 Set target tab ke Laporan (index 3) sebelum navigate
        violationProvider.setTargetTab(3);

        // Kembali ke dashboard dan pindah ke tab Laporan (index 3)
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed('/dashboard');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✗ Gagal mencatat tindakan'),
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
        title: const Text('Berikan Tindakan'),
        backgroundColor: Colors.blue.shade700,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Student Info Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Siswa: ${widget.studentName}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pelanggaran: ${widget.violation.jenisPerlanggaran}',
                      style: const TextStyle(
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Form
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Jenis Tindakan',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _jenisTindakanController,
                    decoration: InputDecoration(
                      labelText: 'Jenis Tindakan (wajib)',
                      hintText: 'Contoh: Surat Teguran, Panggilan Orang Tua, dll',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Jenis tindakan wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Deskripsi Tindakan (opsional)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _deskripsiController,
                    decoration: InputDecoration(
                      labelText: 'Deskripsi',
                      hintText: 'Jelaskan detail tindakan yang diberikan',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Tanggal Tindakan',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _selectDate,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        _selectedDate != null
                            ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                            : 'Pilih Tanggal',
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submitAction,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade600,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'SIMPAN TINDAKAN',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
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
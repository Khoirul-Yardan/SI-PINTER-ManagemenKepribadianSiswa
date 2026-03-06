import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../models/student_model.dart';
import '../services/student_import_service.dart';
import '../services/supabase_service.dart';
import '../providers/auth_provider.dart';

class StudentImportScreen extends StatefulWidget {
  final String tahunPelajaran;

  const StudentImportScreen({
    Key? key,
    required this.tahunPelajaran,
  }) : super(key: key);

  @override
  State<StudentImportScreen> createState() => _StudentImportScreenState();
}

class _StudentImportScreenState extends State<StudentImportScreen> {
  List<Student> _parsedStudents = [];
  List<String> _validationErrors = [];
  bool _isLoading = false;
  int _step = 0; // 0: select file, 1: preview, 2: confirm

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        allowMultiple: false,
      );

      if (result != null) {
        final file = File(result.files.single.path!);
        setState(() {
          _isLoading = true;
          _validationErrors = [];
        });

        try {
          // Parse JSON file
          final rawData = await StudentImportService.parseJsonFile(file);
          
          if (rawData.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('File JSON kosong')),
            );
            return;
          }

          // Map to Student model
          final students = <Student>[];
          for (var item in rawData) {
            try {
              final student = StudentImportService.mapJsonToStudent(
                item,
                widget.tahunPelajaran,
              );
              students.add(student);
            } catch (e) {
              // Skip invalid items
              continue;
            }
          }

          // Validate all students
          final errors = StudentImportService.validateAllStudents(students);

          setState(() {
            _parsedStudents = students;
            _validationErrors = errors;
            _isLoading = false;
            _step = 1; // Move to preview
          });
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
          setState(() => _isLoading = false);
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error memilih file: $e')),
      );
    }
  }

  Future<void> _importStudents() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = context.read<AuthProvider>();
      if (authProvider.currentUser == null) {
        throw Exception('User tidak ditemukan');
      }

      int successCount = 0;
      int failedCount = 0;
      final errors = <String>[];

      for (var student in _parsedStudents) {
        try {
          final result = await SupabaseService.insertStudent(
            nisn: student.nisn,
            namaLengkap: student.namaLengkap,
            jenisKelamin: student.jenisKelamin,
            kelas: student.kelas,
            tahunPelajaran: widget.tahunPelajaran,
            nomorAbsen: student.nomorAbsen,
            tanggalLahir: student.tanggalLahir,
            alamat: student.alamat,
            namaWali: student.namaWali,
            noTeleponWali: student.noTeleponWali,
          );
          
          if (result) {
            successCount++;
          } else {
            failedCount++;
            errors.add('${student.namaLengkap}: Gagal disimpan');
          }
        } catch (e) {
          failedCount++;
          errors.add('${student.namaLengkap}: $e');
        }
      }

      setState(() => _isLoading = false);

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Hasil Import'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Berhasil: $successCount',
                    style: TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (failedCount > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Gagal: $failedCount',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (errors.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          errors.take(5).join('\n'),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  if (successCount > 0) {
                    Navigator.pop(context); // Back to operator screen
                  }
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Import Data Siswa'),
        backgroundColor: Colors.blue.shade800,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _step == 0
              ? _buildSelectFileStep()
              : _step == 1
                  ? _buildPreviewStep()
                  : const SizedBox(),
    );
  }

  Widget _buildSelectFileStep() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.cloud_upload,
            size: 64,
            color: Colors.blue.shade300,
          ),
          const SizedBox(height: 24),
          Text(
            'Pilih File JSON',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Text(
            'Format: JSON dengan field Nama, NIS, JK, Kelas, NISN, Tempat Lahir, Alamat',
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _pickFile,
            icon: const Icon(Icons.attach_file),
            label: const Text('Pilih File'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade700,
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewStep() {
    final hasErrors = _validationErrors.isNotEmpty;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary
          Card(
            color: hasErrors ? Colors.red.shade50 : Colors.green.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasErrors ? '⚠️ Ada Kesalahan' : '✅ Siap Untuk Import',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: hasErrors ? Colors.red.shade700 : Colors.green.shade700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total Data: ${_parsedStudents.length}',
                    style: const TextStyle(fontSize: 14),
                  ),
                  if (!hasErrors)
                    Text(
                      'Siap untuk diimport ke database',
                      style: TextStyle(fontSize: 14, color: Colors.green.shade700),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Errors if any
          if (hasErrors) ...[
            Text(
              'Kesalahan Validasi:',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                border: Border.all(color: Colors.red.shade200),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _validationErrors
                    .take(10)
                    .map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• $e',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.red.shade700,
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ),
            if (_validationErrors.length > 10)
              Text(
                '... dan ${_validationErrors.length - 10} kesalahan lainnya',
                style: TextStyle(fontSize: 12, color: Colors.red.shade700),
              ),
            const SizedBox(height: 16),
          ],
          // Preview table
          Text(
            'Preview Data:',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('No')),
                DataColumn(label: Text('Nama')),
                DataColumn(label: Text('NIS')),
                DataColumn(label: Text('Kelas')),
                DataColumn(label: Text('JK')),
              ],
              rows: _parsedStudents.asMap().entries.map((entry) {
                final index = entry.key;
                final student = entry.value;
                return DataRow(
                  cells: [
                    DataCell(Text('${index + 1}')),
                    DataCell(
                      SizedBox(
                        width: 150,
                        child: Text(
                          student.namaLengkap,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    DataCell(Text(student.nisn)),
                    DataCell(Text(student.kelas)),
                    DataCell(Text(student.jenisKelamin ?? '-')),
                  ],
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 24),
          // Action buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _step = 0;
                      _parsedStudents = [];
                      _validationErrors = [];
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey,
                  ),
                  child: const Text('Kembali'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: hasErrors ? null : _importStudents,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: hasErrors ? Colors.grey : Colors.green,
                  ),
                  child: const Text('Import'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

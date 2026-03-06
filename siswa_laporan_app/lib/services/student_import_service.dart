import 'dart:convert';
import 'dart:io';
import 'package:intl/intl.dart';
import '../models/student_model.dart';

class StudentImportService {
  /// Parse JSON file and convert to Student objects for preview
  static Future<List<Map<String, dynamic>>> parseJsonFile(File file) async {
    try {
      final jsonString = await file.readAsString();
      final jsonData = jsonDecode(jsonString) as List<dynamic>;
      
      final students = <Map<String, dynamic>>[];
      for (var item in jsonData) {
        if (item is Map<String, dynamic>) {
          students.add(item);
        }
      }
      
      return students;
    } catch (e) {
      throw Exception('Gagal membaca file JSON: $e');
    }
  }

  /// Map raw JSON data to Student model
  /// Expects fields: Nama, NIS, JK, Kelas, NISN (for NISN number), Tempat Lahir (for DOB)
  static Student mapJsonToStudent(Map<String, dynamic> data, String tahunPelajaran) {
    try {
      final nama = data['Nama']?.toString() ?? '';
      final nis = data['NIS']?.toString() ?? '';
      final jk = data['JK']?.toString() ?? ''; // L or P
      final kelas = data['Kelas']?.toString() ?? '';
      final nisn = data['NISN']?.toString() ?? ''; // Try to use NISN if available
      final tempatLahir = data['Tempat Lahir']?.toString() ?? ''; // Can contain DOB
      final alamat = data['Alamat']?.toString() ?? '';
      
      // Parse date from string format (e.g., "1/27/11" or "01/27/2011")
      DateTime? tanggalLahir;
      if (tempatLahir.isNotEmpty) {
        try {
          // Try parsing as date format
          tanggalLahir = _parseDate(tempatLahir);
        } catch (e) {
          // If parsing fails, just ignore
          tanggalLahir = null;
        }
      }
      
      // Map gender
      String? jenisKelamin;
      if (jk.isNotEmpty) {
        if (jk.toUpperCase() == 'L') {
          jenisKelamin = 'Laki-laki';
        } else if (jk.toUpperCase() == 'P') {
          jenisKelamin = 'Perempuan';
        }
      }
      
      return Student(
        id: nis, // Use NIS as ID for now, will be replaced by Supabase
        nisn: nisn.isNotEmpty ? nisn : nis, // Use NISN if available, else NIS
        namaLengkap: nama,
        jenisKelamin: jenisKelamin,
        kelas: kelas,
        tahunPelajaran: tahunPelajaran,
        nomorAbsen: null,
        tanggalLahir: tanggalLahir,
        alamat: alamat.isNotEmpty ? alamat : null,
        namaWali: null,
        noTeleponWali: null,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      throw Exception('Gagal mapping data: $e');
    }
  }

  /// Parse various date formats
  static DateTime _parseDate(String dateString) {
    // Try different date formats
    const formats = [
      'M/d/yy',
      'MM/dd/yy',
      'M/d/yyyy',
      'MM/dd/yyyy',
      'd/M/yy',
      'dd/MM/yy',
      'd/M/yyyy',
      'dd/MM/yyyy',
      'yyyy-MM-dd',
    ];

    for (var format in formats) {
      try {
        final date = DateFormat(format, 'id_ID').parse(dateString);
        // If year is less than 2000, add 100 years (2-digit year handling)
        if (date.year < 2000) {
          return DateTime(date.year + 100, date.month, date.day);
        }
        return date;
      } catch (e) {
        continue;
      }
    }

    throw FormatException('Tidak dapat memparse tanggal: $dateString');
  }

  /// Validate student data
  static List<String> validateStudent(Student student, int index) {
    final errors = <String>[];

    if (student.namaLengkap.isEmpty) {
      errors.add('Baris $index: Nama siswa tidak boleh kosong');
    }

    if (student.nisn.isEmpty) {
      errors.add('Baris $index: NISN/NIS tidak boleh kosong');
    }

    if (student.kelas.isEmpty) {
      errors.add('Baris $index: Kelas tidak boleh kosong');
    }

    // Check NISN/NIS format (should be numeric)
    if (student.nisn.isNotEmpty && !RegExp(r'^\d+$').hasMatch(student.nisn)) {
      errors.add('Baris $index: NISN/NIS harus berupa angka');
    }

    return errors;
  }

  /// Validate all students
  static List<String> validateAllStudents(List<Student> students) {
    final errors = <String>[];
    final nisnSet = <String>{};

    for (var i = 0; i < students.length; i++) {
      final studentErrors = validateStudent(students[i], i + 1);
      errors.addAll(studentErrors);

      // Check for duplicate NISN
      if (nisnSet.contains(students[i].nisn)) {
        errors.add('Baris ${i + 1}: NISN ${students[i].nisn} sudah ada di dalam file');
      }
      nisnSet.add(students[i].nisn);
    }

    return errors;
  }
}

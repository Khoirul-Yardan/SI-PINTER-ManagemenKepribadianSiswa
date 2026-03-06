// lib/providers/violation_provider.dart
import 'package:flutter/material.dart';
import '../models/violation_model.dart';
import '../models/action_model.dart' as action_models;
import '../models/student_model.dart';
import '../models/user_model.dart' as user_models;
import '../services/supabase_service.dart';

class ViolationProvider extends ChangeNotifier {
  List<Violation> _violations = [];
  List<Student> _students = [];
  List<user_models.AppUser> _users = [];
  List<action_models.ActionLog> _actions = [];
  List<action_models.ActionLog> _reports = [];
  bool _isLoading = false;
  int _targetTabIndex = 0; // 🔥 Track which tab to open

  List<Violation> get violations => _violations;
  List<action_models.ActionLog> get actions => _actions;
  List<action_models.ActionLog> get reports => _reports;
  bool get isLoading => _isLoading;
  int get targetTabIndex => _targetTabIndex;

  ViolationProvider() {
    loadData();
  }

  /// Set target tab to open in dashboard (then resets to 0)
  void setTargetTab(int tabIndex) {
    _targetTabIndex = tabIndex;
    print('🎯 [ViolationProvider] Setting target tab: $tabIndex');
    notifyListeners();
  }

  /// Get target tab and reset it
  int getAndResetTargetTab() {
    final tab = _targetTabIndex;
    _targetTabIndex = 0;
    return tab;
  }

  Future<void> loadData({String? tahunPelajaran}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final allViolations = await SupabaseService.getViolations();
      final allStudents = await SupabaseService.getStudents();
      _users = await SupabaseService.getUsers();
      _actions = await SupabaseService.getActions();

      // 🔥 Filter by tahun_pelajaran if provided
      if (tahunPelajaran != null && tahunPelajaran.isNotEmpty) {
        print('📌 [ViolationProvider.loadData] Filtering by tahun_pelajaran: $tahunPelajaran');
        
        // Filter students by tahun_pelajaran
        _students = allStudents.where((s) {
          final match = s.tahunPelajaran == tahunPelajaran;
          if (!match) {
            print('   ⏭️ Skip student ${s.namaLengkap} (tahun: ${s.tahunPelajaran}, expected: $tahunPelajaran)');
          }
          return match;
        }).toList();
        
        // Get student IDs for filtering violations
        final studentIds = _students.map((s) => s.id).toSet();
        _violations = allViolations.where((v) => studentIds.contains(v.studentId)).toList();
        
        print('   ✅ Filtered to ${_students.length} students and ${_violations.length} violations');
      } else {
        _violations = allViolations;
        _students = allStudents;
      }

      print('📌 [ViolationProvider] Loaded:');
      print('   - ${_violations.length} violations');
      print('   - ${_students.length} students');
      print('   - ${_users.length} users');
      print('   - ${_actions.length} actions');
      
      // 🔍 DEBUG: Print ID formats
      if (_violations.isNotEmpty) {
        print('   📍 First Violation: ID=${_violations.first.id}, StudentID=${_violations.first.studentId}');
      }
      if (_students.isNotEmpty) {
        print('   👤 First Student: ID=${_students.first.id}, Name=${_students.first.namaLengkap}');
      }

      await _enrichViolationsWithGuruNames();

      // 🔥 Filter actions dengan status 'approved' untuk tab Laporan
      _reports = _actions.where((a) => a.status == 'approved').toList();
      
      // 🔥 Debug: Show aggregated data
      final aggregated = getAggregatedViolationsByStudent();
      print('✅ [ViolationProvider] Aggregated: ${aggregated.length} students with violations');
      for (var entry in aggregated.entries) {
        print('   - ${entry.value['nama']}: ${(entry.value['violations'] as List).length} violations');
      }
      
      print('✅ [ViolationProvider] Loaded ${_violations.length} violations, ${_actions.length} actions, ${_reports.length} reports (approved: ${_reports.length})');
    } catch (e) {
      print('Error loading data: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _enrichViolationsWithGuruNames() async {
    final enrichedViolations = <Violation>[];

    for (var violation in _violations) {
      try {
        final guru = await SupabaseService.getUserById(violation.guruInputId);
        enrichedViolations.add(
          Violation(
            id: violation.id,
            studentId: violation.studentId,
            jenisPerlanggaran: violation.jenisPerlanggaran,
            deskripsi: violation.deskripsi,
            tingkatBerat: violation.tingkatBerat,
            skorPerlanggaran: violation.skorPerlanggaran,
            tanggalPerlanggaran: violation.tanggalPerlanggaran,
            tempatKejadian: violation.tempatKejadian,
            guruInputId: violation.guruInputId,
            guruInputNama: guru?.nama ?? 'Unknown',
            createdAt: violation.createdAt,
          ),
        );
      } catch (e) {
        print('Error enriching violation ${violation.id}: $e');
        enrichedViolations.add(violation);
      }
    }

    _violations = enrichedViolations;
  }

  Student? _getStudentById(String studentId) {
    try {
      return _students.firstWhere((s) => s.id == studentId);
    } catch (e) {
      // Student not found
      return null;
    }
  }

  user_models.AppUser? _getUserById(String userId) {
    try {
      return _users.firstWhere((u) => u.id == userId);
    } catch (e) {
      return null;
    }
  }

  Future<bool> addViolation({
    required String studentId,
    required String jenisPerlanggaran,
    required int skorPerlanggaran,
    String? deskripsi,
    DateTime? tanggalPerlanggaran,
    String? guruInputId,
  }) async {
    try {
      print('➕ [ViolationProvider] Adding violation: studentId=$studentId, jenis=$jenisPerlanggaran');
      final success = await SupabaseService.insertViolation(
        studentId: studentId,
        jenisPerlanggaran: jenisPerlanggaran,
        skorPerlanggaran: skorPerlanggaran,
        deskripsi: deskripsi,
        tanggalPerlanggaran: tanggalPerlanggaran ?? DateTime.now(),
        guruInputId: guruInputId ?? '',
      );

      if (success) {
        print('✅ [ViolationProvider] Violation added, reloading data...');
        await loadData();
        return true;
      }
      print('❌ [ViolationProvider] Failed to add violation');
      return false;
    } catch (e) {
      print('❌ [ViolationProvider] Error adding violation: $e');
      return false;
    }
  }

  // lib/providers/violation_provider.dart (bagian addAction dan updateActionStatus)

Future<bool> addAction({
  required String violationId,
  required String jenisTindakan,
  String? deskripsi,
  DateTime? tanggalTindakan,
  String? guruBkId,
}) async {
  try {
    // 1. Insert action
    final success = await SupabaseService.insertAction(
      violationId: violationId,
      jenisTindakan: jenisTindakan,
      deskripsi: deskripsi,
      tanggalTindakan: tanggalTindakan ?? DateTime.now(),
      guruBkId: guruBkId ?? '',
    );

    if (!success) return false;

    // 2. Ambil action yang baru dibuat (opsional, bisa langsung set status 'approved')
    // Karena kita ingin langsung approved, kita update status action menjadi 'approved'
    // Dapatkan actionId terbaru untuk violation ini
    final latestActions = await SupabaseService.getActionsByViolationId(violationId);
    if (latestActions.isNotEmpty) {
      final newestAction = latestActions.last;
      await SupabaseService.updateActionStatus(newestAction.id, 'approved');
    }

    await loadData(); // reload semua data
    return true;
  } catch (e) {
    print('Error adding action: $e');
    return false;
  }
}
  Future<bool> updateActionStatus(String actionId, String status) async {
    try {
      final success = await SupabaseService.updateActionStatus(actionId, status);
      if (success) {
        await loadData();
        return true;
      }
      return false;
    } catch (e) {
      print('Error updating action status: $e');
      return false;
    }
  }

  Future<List<Violation>> getViolationsByStudentId(String studentId) async {
    return await SupabaseService.getViolationsByStudentId(studentId);
  }

  Future<int> getTotalScoreByStudentId(String studentId) async {
    return await SupabaseService.getTotalScoreByStudentId(studentId);
  }

  Future<List<action_models.ActionLog>> getActionsByViolationId(String violationId) async {
    return await SupabaseService.getActionsByViolationId(violationId);
  }

  String getActionStatusByViolationId(String violationId) {
  try {
    final action = _actions.firstWhere((a) => a.violationId == violationId);
    return action.status;
  } catch (e) {
    return 'Belum ada tindakan';
  }
}

  String getActionStatusDisplay(String status) {
    switch (status) {
      case 'approved':
        return 'Selesai';
      case 'pending':
        return 'Pending';
      case 'rejected':
        return 'Ditolak';
      case 'Belum ada tindakan':
        return 'Belum ada tindakan';
      default:
        return status;
    }
  }

  Color getActionStatusColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'rejected':
        return Colors.red;
      case 'Belum ada tindakan':
        return Colors.grey;
      default:
        return Colors.blue;
    }
  }

  /// 🔥 Get list of violations that are PENDING (not yet approved)
  List<String> getPendingViolationIds() {
    return _actions
        .where((a) => a.status == 'pending')
        .map((a) => a.violationId)
        .toList();
  }

  /// 🔥 Get list of violations that are APPROVED (completed)
  List<String> getApprovedViolationIds() {
    return _actions
        .where((a) => a.status == 'approved')
        .map((a) => a.violationId)
        .toList();
  }

  Future<List<action_models.ActionLog>> getSelesaiActions() async {
    return _actions.where((a) => a.status == 'approved').toList();
  }

  Map<String, Map<String, dynamic>> getAggregatedViolationsByStudent() {
    Map<String, Map<String, dynamic>> result = {};

    print('🔍 [ViolationProvider.getAggregated] Starting aggregation:');
    print('   - Total violations: ${_violations.length}');
    print('   - Total students: ${_students.length}');
    
    for (var violation in _violations) {
      final student = _getStudentById(violation.studentId);
      
      if (student == null) {
        print('   ⚠️ Student NOT FOUND for violation ${violation.id} (studentId: ${violation.studentId})');
        print('      Available students: ${_students.map((s) => s.id).toList()}');
        continue;
      }
      
      if (!result.containsKey(violation.studentId)) {
        result[violation.studentId] = {
          'studentId': violation.studentId,
          'nisn': student.nisn,
          'nama': student.namaLengkap,
          'kelas': student.kelas,
          'tahunPelajaran': student.tahunPelajaran ?? '-',
          'violations': [],
          'totalScore': 0,
          'lastViolationDate': DateTime.now(),
        };
      }
      result[violation.studentId]!['violations'].add(violation);
      result[violation.studentId]!['totalScore'] += violation.skorPerlanggaran;
      result[violation.studentId]!['lastViolationDate'] = violation.tanggalPerlanggaran;
    }

    print('   ✅ Aggregation complete: ${result.length} students with violations');
    return result;
  }

  List<Map<String, dynamic>> getEnhancedReports() {
    List<Map<String, dynamic>> enhancedReports = [];

    for (var report in _reports) {
      Violation? violation;
      try {
        violation = _violations.firstWhere((v) => v.id == report.violationId);
      } catch (e) {
        continue;
      }

      final student = _getStudentById(violation.studentId);
      if (student == null) continue;

      final guruBk = _getUserById(report.guruBkId);
      final guruBkNama = guruBk?.nama ?? 'Guru Tidak Diketahui';
      final guruPelapor = violation.guruInputNama;

      enhancedReports.add({
        'id': report.id,
        'violationId': report.violationId,
        'jenisTindakan': report.jenisTindakan,
        'deskripsi': report.deskripsi,
        'tanggalTindakan': report.tanggalTindakan,
        'guruBkId': report.guruBkId,
        'guruBkNama': guruBkNama,
        'guruPelaporNama': guruPelapor,
        'status': report.status,
        'createdAt': report.createdAt,
        'studentId': student.id,
        'namaStudent': student.namaLengkap,
        'kemampuan': student.nisn,
        'kelas': student.kelas,
        'tahunPelajaran': student.tahunPelajaran,
      });
    }

    return enhancedReports;
  }

  List<String> getUniqueKelasFromReports() {
    final enhancedReports = getEnhancedReports();
    final kelasList = enhancedReports
        .map((r) => r['kelas'] as String)
        .toSet()
        .toList();
    kelasList.sort();
    return kelasList;
  }

  /// Hapus pelanggaran dengan pengecekan role
  Future<bool> deleteReportByOwner(String violationId, String currentGuruId, {String? userRole}) async {
    try {
      Violation? violation;
      try {
        violation = _violations.firstWhere((v) => v.id == violationId);
      } catch (e) {
        print('❌ Violation not found in local list');
        return false;
      }

      print('[SEARCH] [ViolationProvider] Delete check:');
      print('   Violation ID: $violationId');
      print('   User Role: "$userRole" (empty=${userRole?.isEmpty ?? true})');
      print('   Violation owner: ${violation.guruInputId}');
      print('   Current guru: $currentGuruId');

      // Jika operator/admin, bisa hapus semua pelanggaran
      // Jika bukan, hanya bisa hapus milik sendiri
      final isOperator = userRole?.toLowerCase() == 'operator' || userRole?.toLowerCase() == 'admin';
      final isEmpty = (userRole?.isEmpty ?? true) || (currentGuruId.isEmpty);
      
      print('   Is Operator: $isOperator, Is Empty: $isEmpty');

      // If role/guru ID is empty, allow operator panel to delete (assume it's operator)
      // Otherwise check role permission
      if (!isEmpty && !isOperator) {
        if (violation.guruInputId != currentGuruId) {
          print('[ERROR] Error: Guru hanya bisa menghapus pelanggaran yang diinputnya sendiri');
          print('   Need to match: ${violation.guruInputId} == $currentGuruId');
          return false;
        }
      } else if (isEmpty) {
        print('[WARNING] Empty role/ID detected, allowing deletion (assuming operator)');
      }

      print('[OK] [ViolationProvider] Delete allowed, proceeding...');

      final success = await SupabaseService.deleteViolation(violationId);
      if (success) {
        _violations.removeWhere((v) => v.id == violationId);
        _reports.removeWhere((a) => a.violationId == violationId);
        _actions.removeWhere((a) => a.violationId == violationId);
        notifyListeners();
        print('[OK] Violation deleted successfully from provider');
        return true;
      }
      print('[ERROR] Failed to delete violation from database');
      return false;
    } catch (e) {
      print('[ERROR] Error deleting report: $e');
      return false;
    }
  }

  /// Method deleteReport - pastikan dipanggil dengan 3 argumen
  Future<bool> deleteReport(String violationId, String currentGuruId, String userRole) async {
    return deleteReportByOwner(violationId, currentGuruId, userRole: userRole);
  }

  Map<String, Map<String, dynamic>> getAggregatedViolationsByKelas(String kelas) {
    Map<String, Map<String, dynamic>> result = {};

    for (var violation in _violations) {
      final student = _getStudentById(violation.studentId);
      if (student == null || student.kelas != kelas) continue;

      if (!result.containsKey(violation.studentId)) {
        result[violation.studentId] = {
          'studentId': violation.studentId,
          'nisn': student.nisn,
          'nama': student.namaLengkap,
          'kelas': student.kelas,
          'tahunPelajaran': student.tahunPelajaran ?? '-',
          'violations': [],
          'totalScore': 0,
          'lastViolationDate': DateTime.now(),
        };
      }
      result[violation.studentId]!['violations'].add(violation);
      result[violation.studentId]!['totalScore'] += violation.skorPerlanggaran;
      result[violation.studentId]!['lastViolationDate'] = violation.tanggalPerlanggaran;
    }

    return result;
  }

  List<Map<String, dynamic>> getEnhancedReportsSorted({String? filterKelas}) {
    List<Map<String, dynamic>> enhancedReports = [];

    for (var report in _reports) {
      Violation? violation;
      try {
        violation = _violations.firstWhere((v) => v.id == report.violationId);
      } catch (e) {
        continue;
      }

      final student = _getStudentById(violation.studentId);
      if (student == null) continue;

      if (filterKelas != null && student.kelas != filterKelas) continue;

      final guruBk = _getUserById(report.guruBkId);
      final guruPelapor = _getUserById(violation.guruInputId);

      enhancedReports.add({
        'actionId': report.id,
        'violationId': report.violationId,
        'jenisTindakan': report.jenisTindakan,
        'deskripsi': report.deskripsi,
        'tanggalTindakan': report.tanggalTindakan,
        'status': report.status,
        'createdAt': report.createdAt,
        'nisn': student.nisn,
        'namaStudent': student.namaLengkap,
        'kelas': student.kelas,
        'jenisPelanggaran': violation.jenisPerlanggaran,
        'skorPelanggaran': violation.skorPerlanggaran,
        'tanggalPelanggaran': violation.tanggalPerlanggaran,
        'guruBkNama': guruBk?.nama ?? 'Unknown',
        'guruBkEmail': guruBk?.email ?? '',
        'guruPelaporNama': guruPelapor?.nama ?? 'Unknown',
        'guruPelaporEmail': guruPelapor?.email ?? '',
      });
    }

    enhancedReports.sort((a, b) {
      if (a['status'] == 'selesai' && b['status'] != 'selesai') return 1;
      if (a['status'] != 'selesai' && b['status'] == 'selesai') return -1;
      return (b['skorPelanggaran'] as int).compareTo(a['skorPelanggaran'] as int);
    });

    return enhancedReports;
  }
}
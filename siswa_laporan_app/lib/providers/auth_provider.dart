// lib/providers/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';
import '../models/guru_role_model.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  AppUser? _currentUser;
  List<GuruRole> _userRoles = [];
  List<Map<String, dynamic>> _waliAssignments = []; // Tambahan: daftar wali assignments
  String _currentTahunAjar = '2024/2025';
  bool _isLoading = false;
  String? _errorMessage;
  bool _isFetchingRoles = false;
  String? _selectedRole;
  bool _isChangingTahun = false;

  AppUser? get currentUser => _currentUser;
  List<GuruRole> get userRoles => _userRoles;
  String get currentTahunAjar => _currentTahunAjar;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _currentUser != null;
  String? get selectedRole => _selectedRole;
  bool get isChangingTahun => _isChangingTahun;

  List<GuruRole> get activeRoles {
    final active = _userRoles
        .where((r) => r.tahunPelajaran == _currentTahunAjar)
        .toList();
    print('📚 [AuthProvider.activeRoles] Active roles for $currentTahunAjar: ${active.length}');
    for (var role in active) {
      print('   - ${role.role} (kelas: ${role.kelasAssigned})');
    }
    return active;
  }

  List<String> get availableRolesForCurrentYear {
    return activeRoles.map((r) => r.role).toSet().toList();
  }

  bool hasRole(String role) => activeRoles.any((r) => r.role == role);

  // 🔥 Fungsi baru: apakah user dapat memberikan tindakan?
  bool get canTakeAction {
    if (_currentUser == null) return false;
    // Admin/operator selalu bisa
    if (_currentUser!.isAdmin || _currentUser!.isOperator) return true;
    // Guru hanya bisa jika punya role BK atau ketertiban
    return hasRole('bk') || hasRole('ketertiban');
  }

  // Apakah user dapat melihat semua pelanggaran (tanpa filter kelas)?
  bool get canViewAllViolations {
    if (_currentUser == null) return false;
    return _currentUser!.isAdmin || 
           _currentUser!.isOperator || 
           hasRole('bk') || 
           hasRole('ketertiban');
  }

  bool get isWaliKelas => activeRoles.any((r) => r.isWaliKelas);

  // Getter waliKelasId yang mengambil dari _waliAssignments (tabel kelas_wali)
  // lib/providers/auth_provider.dart

String? get waliKelasId {
  if (_waliAssignments.isEmpty) {
    print('🔐 [AuthProvider] _waliAssignments kosong');
    return null;
  }
  try {
    // Ambil assignment pertama (asumsi satu wali per tahun)
    final first = _waliAssignments.first;
    final kelasTahun = first['kelas_tahun'];
    final kelas = kelasTahun?['kelas'];
    final namaKelas = kelas?['nama_kelas'];
    print('🔐 [AuthProvider] waliKelasId = "$namaKelas"');
    return namaKelas;
  } catch (e) {
    print('🔐 [AuthProvider] Error getting kelas name: $e');
    return null;
  }
}

  List<String> get availableTahunAjar =>
      _userRoles.map((r) => r.tahunPelajaran).toSet().toList()
        ..sort((a, b) => b.compareTo(a));

  void setSelectedRole(String role) {
    _selectedRole = role;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final success = await _authService.login(email, password);
      if (success) {
        _currentUser = _authService.currentUser;
        if (_currentUser != null) {
          await _loadUserRoles();
          if (availableTahunAjar.isNotEmpty) {
            _currentTahunAjar = availableTahunAjar.first;
            print('✅ Auto-selected tahun ajar: $_currentTahunAjar');
          }
        }
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = 'Email atau password salah';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _loadUserRoles() async {
    if (_currentUser == null) return;

    if (_currentUser!.isOperator) {
      _userRoles = [];
      notifyListeners();
      return;
    }

    if (_isFetchingRoles) {
      print('⚠️ Already fetching roles, skipping...');
      return;
    }

    _isFetchingRoles = true;
    try {
      print('📋 Loading all available years for guru: ${_currentUser!.id}');
      final dbResponse = await Supabase.instance.client
          .from('guru_roles')
          .select()
          .eq('guru_id', _currentUser!.id)
          .timeout(const Duration(seconds: 10));

      if (dbResponse is List) {
        _userRoles = dbResponse.asMap().entries.map((entry) {
          int idx = entry.key;
          var role = entry.value;
          return GuruRole.fromMap(role, role['id'] ?? 'role_$idx');
        }).toList();
      }
      print('✅ Loaded ${_userRoles.length} guru roles for all years');
    } catch (e) {
      print('❌ Error loading user roles: $e');
      _userRoles = [];
    } finally {
      _isFetchingRoles = false;
      notifyListeners();
    }
  }

  Future<void> _fetchRolesForCurrentUser() async {
  if (_currentUser == null || _currentUser!.role != 'guru') return;
  if (_isFetchingRoles) {
    print('⚠️ Already fetching roles, skipping...');
    return;
  }
  _isFetchingRoles = true;
  try {
    print('📚 [AuthProvider] Fetching roles for guru: ${_currentUser!.id}, year: $_currentTahunAjar');
    _userRoles = await SupabaseService.getGuruRolesByYearAndGuru(
      _currentUser!.id,
      _currentTahunAjar,
    );
    
    print('📚 [AuthProvider] Fetched ${_userRoles.length} roles:');
    for (var role in _userRoles) {
      print('   - Role: ${role.role}, Kelas: ${role.kelasAssigned}');
    }

    // Ambil wali assignments dari tabel kelas_wali
    try {
      _waliAssignments = await SupabaseService.getGuruWaliAssignments(
        _currentUser!.id,
        _currentTahunAjar,
      );
      print('📚 [AuthProvider] Fetched ${_waliAssignments.length} wali assignments');
      for (var w in _waliAssignments) {
        print('   - ${w}');
      }
    } catch (e) {
      print('❌ [AuthProvider] Error fetching wali assignments: $e');
      _waliAssignments = [];
    }
  } catch (e) {
    print('❌ Error fetching roles: $e');
  } finally {
    _isFetchingRoles = false;
    notifyListeners();
  }
}

void updateCurrentUserEmail(String newEmail) {
  if (_currentUser == null) return;
  _currentUser = AppUser(
    id: _currentUser!.id,
    email: newEmail,
    nama: _currentUser!.nama,
    role: _currentUser!.role,
    phone: _currentUser!.phone,
    currentTahunAjar: _currentUser!.currentTahunAjar,
    createdAt: _currentUser!.createdAt,
  );
  notifyListeners();
}
  Future<bool> changeTahunAjar(String tahunAjar) async {
    if (_currentUser == null) {
      print('❌ [AuthProvider] No user logged in');
      return false;
    }
    if (_isChangingTahun) {
      print('⏳ [AuthProvider] Already changing tahun ajar, please wait');
      return false;
    }

    _isChangingTahun = true;
    _isLoading = true;
    notifyListeners();

    try {
      print('🔄 [AuthProvider] Changing tahun ajar to: $tahunAjar');

      final success = await SupabaseService.updateCurrentTahunAjar(
        _currentUser!.id,
        tahunAjar,
      ).timeout(const Duration(seconds: 10));

      if (success) {
        print('✅ [AuthProvider] Successfully updated tahun ajar: $tahunAjar');
        _currentTahunAjar = tahunAjar;
        
        // Log perubahan
        print('🔔 [AuthProvider] Current tahun ajar now: $_currentTahunAjar');
        
        // Fetch roles untuk tahun baru
        await _fetchRolesForCurrentUser();

        // Logging background
        _logTahunAjarChange(tahunAjar);

        _isChangingTahun = false;
        _isLoading = false;
        print('📢 [AuthProvider] Notifying listeners of tahun change');
        notifyListeners(); // ← PENTING: ini trigger listener di operator screen
        return true;
      }

      print('❌ [AuthProvider] Failed to update tahun ajar in database');
      _isChangingTahun = false;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      print('❌ [AuthProvider] Error changing tahun ajar: $e');
      _errorMessage = 'Error mengubah tahun ajar: $e';
      _isChangingTahun = false;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _logTahunAjarChange(String tahunAjar) async {
    try {
      await SupabaseService.logAuditTrail(
        userId: _currentUser!.id,
        action: 'CHANGE_TAHUN_AJAR',
        tableName: 'users',
        recordId: _currentUser!.id,
        newValues: {'current_tahun_ajar': tahunAjar},
        tahunAjar: tahunAjar,
      );

      await SupabaseService.logLoginSession(
        _currentUser!.id,
        tahunAjar,
        null,
      );
    } catch (e) {
      print('⚠️ Error logging tahun ajar change: $e');
    }
  }

  Future<void> logout() async {
    if (_currentUser != null) {
      try {
        await SupabaseService.logLogoutSession(_currentUser!.id);
      } catch (e) {
        print('⚠️ Error logging logout: $e');
      }
    }
    await _authService.logout();
    _currentUser = null;
    _userRoles = [];
    _waliAssignments = []; // Reset wali assignments
    _currentTahunAjar = '2024/2025';
    _selectedRole = null;
    _isChangingTahun = false;
    notifyListeners();
  }
}
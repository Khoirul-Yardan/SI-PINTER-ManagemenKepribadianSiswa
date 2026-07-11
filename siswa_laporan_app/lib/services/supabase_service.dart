import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../models/student_model.dart';
import '../models/user_model.dart' as user_models;
import '../models/violation_model.dart';
import '../models/action_model.dart';
import '../models/guru_role_model.dart';
import '../models/kelas_model.dart';

/// Layanan Supabase untuk semua operasi CRUD
class SupabaseService {
  static final _client = Supabase.instance.client;

  // ==================== AUTH ====================

  /// Sign in dengan email dan password (check dari database)
  static Future<user_models.AppUser?> signIn(
    String email,
    String password,
  ) async {
    try {
      print('🔐 [SupabaseService] signIn() - Email: $email');

      String emailLower = email.toLowerCase().trim();
      print('🔐 [SupabaseService] Email (normalized): $emailLower');

      String hashedPassword = sha256.convert(utf8.encode(password)).toString();
      print('🔐 [SupabaseService] Password hashed: $hashedPassword');

      // Query database
      final response = await _client
          .from('users')
          .select()
          .eq('email', emailLower)
          .maybeSingle();

      if (response == null) {
        print('❌ [SupabaseService] User NOT found for email: $emailLower');
        throw Exception('User dengan email "$emailLower" tidak ditemukan');
      }

      String? storedHash = response['password_hash'];
      if (storedHash == null || storedHash.isEmpty) {
        throw Exception('Password belum di-set untuk user ini');
      }

      if (storedHash != hashedPassword) {
        throw Exception('Password salah untuk email: $emailLower');
      }

      final user = user_models.AppUser.fromMap(
        response as Map<String, dynamic>,
        response['id'],
      );

      await logLoginSession(user.id, user.currentTahunAjar, null);

      return user;
    } catch (e) {
      print('❌ [SupabaseService] signIn ERROR: $e');
      rethrow;
    }
  }

  /// Sign out
  static Future<void> signOut() async {
    print('User logged out');
  }

  /// Cek user saat ini
  static user_models.AppUser? getCurrentUser() => null;

  // ==================== USERS (GURU & OPERATOR) ====================

  /// Ambil semua user dengan filter optional
  static Future<List<user_models.AppUser>> getUsers({
    String? role,
  }) async {
    try {
      var data;
      if (role != null) {
        data = await _client.from('users').select().eq('role', role).order('nama');
      } else {
        data = await _client.from('users').select().order('nama');
      }
      return (data as List)
          .map((m) => user_models.AppUser.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('Error getting users: $e');
      return [];
    }
  }

  /// Ambil user berdasarkan email
  static Future<user_models.AppUser?> getUserByEmail(String email) async {
    try {
      final data = await _client
          .from('users')
          .select()
          .eq('email', email)
          .maybeSingle();
      if (data == null) return null;
      return user_models.AppUser.fromMap(data as Map<String, dynamic>, data['id']);
    } catch (e) {
      return null;
    }
  }

  /// Ambil user berdasarkan ID
  static Future<user_models.AppUser?> getUserById(String id) async {
    try {
      final data = await _client
          .from('users')
          .select()
          .eq('id', id)
          .maybeSingle();
      if (data == null) return null;
      return user_models.AppUser.fromMap(data as Map<String, dynamic>, data['id']);
    } catch (e) {
      return null;
    }
  }

  /// Tambah user baru LANGSUNG ke database
  static Future<bool> insertUser({
    required String email,
    required String nama,
    required String password,
    required String role,
    String? phone,
  }) async {
    try {
      print('➕ Menambahkan user: $email ($role)');
      final userId = const Uuid().v4();
      final hashedPassword = sha256.convert(utf8.encode(password)).toString();

      await _client.from('users').insert({
        'id': userId,
        'email': email,
        'nama': nama,
        'role': role,
        'phone': phone,
        'password_hash': hashedPassword,
        'current_tahun_ajar': '2024/2025',
        'created_at': DateTime.now().toIso8601String(),
      });

      print('✅ User "$nama" berhasil ditambahkan');
      return true;
    } catch (e) {
      print('❌ Error adding user: $e');
      return false;
    }
  }

  /// Tambah atau update operator account dengan password
  static Future<bool> createOrUpdateOperator({
    required String email,
    required String nama,
    required String password,
    String? phone,
  }) async {
    try {
      print('➕ Setting up operator account: $email');
      final hashedPassword = sha256.convert(utf8.encode(password)).toString();
      final existing = await _client
          .from('users')
          .select()
          .eq('email', email)
          .maybeSingle();

      if (existing != null) {
        print('🔄 Updating existing operator: $email');
        await _client.from('users').update({
          'password_hash': hashedPassword,
          'nama': nama,
          'phone': phone,
        }).eq('email', email);
      } else {
        print('➕ Creating new operator: $email');
        final operatorId = const Uuid().v4();
        await _client.from('users').insert({
          'id': operatorId,
          'email': email,
          'nama': nama,
          'role': 'operator',
          'phone': phone,
          'password_hash': hashedPassword,
          'current_tahun_ajar': '2024/2025',
          'created_at': DateTime.now().toIso8601String(),
        });
      }
      print('✅ Operator account ready: $email');
      return true;
    } catch (e) {
      print('❌ Error creating operator: $e');
      return false;
    }
  }

  /// Get or create operator (backwards compatibility)
  static Future<user_models.AppUser?> getOrCreateOperator() async {
    try {
      final response = await _client
          .from('users')
          .select()
          .eq('email', 'operator@sekolah.com')
          .eq('role', 'operator')
          .maybeSingle();

      if (response != null) {
        return user_models.AppUser.fromMap(response as Map<String, dynamic>, response['id']);
      }

      await createOrUpdateOperator(
        email: 'operator@sekolah.com',
        nama: 'Operator Sekolah',
        password: 'Operator@123',
        phone: '085123456789',
      );

      return await _client
          .from('users')
          .select()
          .eq('email', 'operator@sekolah.com')
          .maybeSingle()
          .then((r) => r != null ? user_models.AppUser.fromMap(r as Map<String, dynamic>, r['id']) : null);
    } catch (e) {
      print('❌ Error getting/creating operator: $e');
      return null;
    }
  }

  /// Update user
  static Future<bool> updateUser(
    String id, {
    required String nama,
    String? phone,
  }) async {
    try {
      await _client.from('users').update({
        'nama': nama,
        'phone': phone,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', id);
      return true;
    } catch (e) {
      print('Error updating user: $e');
      return false;
    }
  }

  /// Hapus user (guru)
  static Future<bool> deleteUser(String id) async {
    try {
      await _client.from('users').delete().eq('id', id);
      print('✓ User dengan ID $id berhasil dihapus');
      return true;
    } catch (e) {
      print('Error deleting user: $e');
      return false;
    }
  }

  // ==================== KELAS MANAGEMENT ====================

  /// Create kelas baru
  static Future<Kelas?> createKelas(String namaKelas) async {
    try {
      print('➕ [Kelas] Creating kelas: $namaKelas');
      final kelasId = const Uuid().v4();
      final now = DateTime.now().toIso8601String();

      await _client.from('kelas').insert({
        'id': kelasId,
        'nama_kelas': namaKelas,
        'created_at': now,
        'updated_at': now,
      });

      print('✅ [Kelas] Kelas created: $namaKelas');
      return Kelas(
        id: kelasId,
        namaKelas: namaKelas,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    } catch (e) {
      print('❌ [Kelas] Error creating kelas: $e');
      return null;
    }
  }

  /// Get semua kelas (sudah ascending berdasarkan nama_kelas)
  static Future<List<Kelas>> getAllKelas() async {
    try {
      print('📋 [Kelas] Getting all kelas');
      final data = await _client
          .from('kelas')
          .select()
          .order('nama_kelas');
      return (data as List)
          .map((m) => Kelas.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('❌ [Kelas] Error getting kelas: $e');
      return [];
    }
  }

  /// Hapus kelas (cascade akan menghapus relasi di kelas_tahun, kelas_wali, kelas_bk jika ada foreign key on delete cascade)
  static Future<bool> deleteKelas(String kelasId) async {
    try {
      print('🗑️ [Kelas] Deleting kelas: $kelasId');
      await _client.from('kelas').delete().eq('id', kelasId);
      print('✅ Kelas deleted successfully');
      return true;
    } catch (e) {
      print('❌ Error deleting kelas: $e');
      return false;
    }
  }

  /// Create kelas_tahun (link kelas ke tahun pelajaran)
  static Future<KelasTahun?> createKelasTahun(String kelasId, String tahunPelajaran) async {
    try {
      print('➕ [KelasTahun] Creating kelas_tahun for kelas: $kelasId, tahun: $tahunPelajaran');

      // Check if already exists
      try {
        final existing = await _client
            .from('kelas_tahun')
            .select()
            .eq('kelas_id', kelasId)
            .eq('tahun_pelajaran', tahunPelajaran);
        if (existing.isNotEmpty) {
          print('ℹ️  [KelasTahun] Record already exists, returning existing');
          final data = existing.first as Map<String, dynamic>;
          return KelasTahun(
            id: data['id'] as String,
            kelasId: kelasId,
            tahunPelajaran: tahunPelajaran,
            createdAt: DateTime.parse(data['created_at'] as String),
            updatedAt: DateTime.parse(data['updated_at'] as String),
          );
        }
      } catch (e) {
        print('⚠️  [KelasTahun] Error checking existing: $e');
      }

      final kelasTahunId = const Uuid().v4();
      final now = DateTime.now().toIso8601String();

      await _client.from('kelas_tahun').insert({
        'id': kelasTahunId,
        'kelas_id': kelasId,
        'tahun_pelajaran': tahunPelajaran,
        'created_at': now,
        'updated_at': now,
      });

      print('✅ [KelasTahun] Created successfully');
      return KelasTahun(
        id: kelasTahunId,
        kelasId: kelasId,
        tahunPelajaran: tahunPelajaran,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    } catch (e) {
      print('❌ [KelasTahun] Error creating kelas_tahun: $e');
      return null;
    }
  }

  /// Get kelas_tahun for specific tahun
  static Future<List<KelasTahun>> getKelasTahunByYear(String tahunPelajaran) async {
    try {
      print('📋 [KelasTahun] Getting kelas for tahun: $tahunPelajaran');
      final data = await _client
          .from('kelas_tahun')
          .select('*, kelas(nama_kelas)')
          .eq('tahun_pelajaran', tahunPelajaran)
          .order('created_at', ascending: false);
      return (data as List)
          .map((m) => KelasTahun.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('❌ [KelasTahun] Error getting kelas_tahun: $e');
      return [];
    }
  }

  /// Add wali guru to kelas_tahun
  static Future<bool> addWaliGuruToKelas(String kelasTahunId, String guruId) async {
    try {
      print('➕ [KelasWali] Adding wali guru: $guruId to kelas_tahun: $kelasTahunId');
      await _client.from('kelas_wali').insert({
        'id': const Uuid().v4(),
        'kelas_tahun_id': kelasTahunId,
        'guru_id': guruId,
        'assigned_at': DateTime.now().toIso8601String(),
      });
      print('✅ [KelasWali] Wali guru added successfully');
      return true;
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        print('ℹ️  [KelasWali] Guru already assigned as wali');
        return true;
      }
      print('❌ [KelasWali] Error adding wali guru: $e');
      return false;
    } catch (e) {
      print('❌ [KelasWali] Error adding wali guru: $e');
      return false;
    }
  }

  /// Add BK guru to kelas_tahun
  static Future<bool> addBKGuruToKelas(String kelasTahunId, String guruId) async {
    try {
      print('➕ [KelasBK] Adding BK guru: $guruId to kelas_tahun: $kelasTahunId');
      await _client.from('kelas_bk').insert({
        'id': const Uuid().v4(),
        'kelas_tahun_id': kelasTahunId,
        'guru_id': guruId,
        'assigned_at': DateTime.now().toIso8601String(),
      });
      print('✅ [KelasBK] BK guru added successfully');
      return true;
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        print('ℹ️  [KelasBK] Guru already assigned as BK');
        return true;
      }
      print('❌ [KelasBK] Error adding BK guru: $e');
      return false;
    } catch (e) {
      print('❌ [KelasBK] Error adding BK guru: $e');
      return false;
    }
  }

  /// Get wali gurus for kelas_tahun
  static Future<List<KelasWali>> getWaliGurusForKelas(String kelasTahunId) async {
    try {
      print('📋 [KelasWali] Getting wali gurus for kelas_tahun: $kelasTahunId');
      final data = await _client
          .from('kelas_wali')
          .select('*, users(id, nama, email)')
          .eq('kelas_tahun_id', kelasTahunId);
      return (data as List)
          .map((m) => KelasWali.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('❌ [KelasWali] Error getting wali gurus: $e');
      return [];
    }
  }

  /// Get BK gurus for kelas_tahun
  static Future<List<KelasBK>> getBKGurusForKelas(String kelasTahunId) async {
    try {
      print('📋 [KelasBK] Getting BK gurus for kelas_tahun: $kelasTahunId');
      final data = await _client
          .from('kelas_bk')
          .select('*, users(id, nama, email)')
          .eq('kelas_tahun_id', kelasTahunId);
      return (data as List)
          .map((m) => KelasBK.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('❌ [KelasBK] Error getting BK gurus: $e');
      return [];
    }
  }

  /// Remove wali guru dari kelas
  static Future<bool> removeWaliGuruFromKelas(String waliId) async {
    try {
      print('🗑️  [KelasWali] Removing wali guru: $waliId');
      await _client.from('kelas_wali').delete().eq('id', waliId);
      print('✅ [KelasWali] Wali guru removed');
      return true;
    } catch (e) {
      print('❌ [KelasWali] Error removing wali guru: $e');
      return false;
    }
  }

  /// Remove BK guru dari kelas
  static Future<bool> removeBKGuruFromKelas(String bkId) async {
    try {
      print('🗑️  [KelasBK] Removing BK guru: $bkId');
      await _client.from('kelas_bk').delete().eq('id', bkId);
      print('✅ [KelasBK] BK guru removed');
      return true;
    } catch (e) {
      print('❌ [KelasBK] Error removing BK guru: $e');
      return false;
    }
  }

  /// Get guru's wali assignments
  static Future<List<Map<String, dynamic>>> getGuruWaliAssignments(String guruId, String tahunPelajaran) async {
    final data = await _client
        .from('kelas_wali')
        .select('*, kelas_tahun(tahun_pelajaran, kelas(nama_kelas))')
        .eq('guru_id', guruId)
        .eq('kelas_tahun.tahun_pelajaran', tahunPelajaran);
    return List<Map<String, dynamic>>.from(data);
  }

  /// Get guru's BK assignments
  static Future<List<Map<String, dynamic>>> getGuruBKAssignments(String guruId, String tahunPelajaran) async {
    try {
      print('📋 [GuruStatus] Getting BK assignments for guru: $guruId, tahun: $tahunPelajaran');
      final data = await _client
          .from('kelas_bk')
          .select('*, kelas_tahun(tahun_pelajaran, kelas(nama_kelas))')
          .eq('guru_id', guruId)
          .eq('kelas_tahun.tahun_pelajaran', tahunPelajaran);
      return List<Map<String, dynamic>>.from(data as List);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST205' || e.code == '42703') {
        print('ℹ️  [GuruStatus] Tables or columns not ready yet - skipping BK assignments');
        return [];
      }
      print('❌ [GuruStatus] Error getting BK assignments: $e');
      return [];
    } catch (e) {
      print('❌ [GuruStatus] Error getting BK assignments: $e');
      return [];
    }
  }

  // ==================== GURU MANAGEMENT ====================

  static const String _defaultGuruPassword = '123456';
  static const String _defaultGuruPasswordHash = '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92';

  static String generateDefaultGuruPasswordHash() {
    final hash = sha256.convert(utf8.encode(_defaultGuruPassword)).toString();
    return hash;
  }

  static Future<user_models.AppUser?> createGuru({
    required String email,
    required String nama,
    String? phone,
    String? waliKelas,
    String role = 'guru',
  }) async {
    try {
      print('➕ [Guru] Creating new guru: $email');
      final guruId = const Uuid().v4();
      final passwordHashToUse = generateDefaultGuruPasswordHash();
      final guruData = {
        'id': guruId,
        'email': email.toLowerCase().trim(),
        'nama': nama,
        'role': role,
        'phone': phone,
        'password_hash': passwordHashToUse,
        'current_tahun_ajar': '2024/2025',
        'created_at': DateTime.now().toIso8601String(),
      };
      await _client.from('users').insert(guruData);
      print('✅ [Guru] Guru "$nama" created successfully');
      return user_models.AppUser(
        id: guruId,
        email: email.toLowerCase().trim(),
        nama: nama,
        role: role,
        phone: phone,
        currentTahunAjar: '2024/2025',
        createdAt: DateTime.now(),
      );
    } on PostgrestException catch (e) {
      print('❌ [Guru] PostgrestException: ${e.message}');
      if (e.code == '42501') {
        print('🚨 [Guru] RLS POLICY ERROR - Update your Supabase RLS policies:');
        rethrow;
      }
      if (e.code == '23505') {
        throw Exception('Email sudah terdaftar: $email');
      }
      rethrow;
    } catch (e) {
      print('❌ [Guru] Error creating guru: $e');
      rethrow;
    }
  }

  static Future<List<user_models.AppUser>> getGurus() async {
    try {
      final data = await _client
          .from('users')
          .select()
          .eq('role', 'guru')
          .order('nama');
      return (data as List)
          .map((m) => user_models.AppUser.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('❌ [Guru] Error getting gurus: $e');
      return [];
    }
  }

  static Future<bool> updateGuru(
    String guruId, {
    required String nama,
    String? phone,
  }) async {
    try {
      print('🔄 [Guru] Updating guru: $guruId');
      await _client.from('users').update({
        'nama': nama,
        'phone': phone,
      }).eq('id', guruId).eq('role', 'guru');
      print('✅ [Guru] Guru updated successfully');
      return true;
    } catch (e) {
      print('❌ [Guru] Error updating guru: $e');
      return false;
    }
  }

  static Future<bool> deleteGuru(String guruId) async {
    try {
      print('🗑️  [Guru] Deleting guru: $guruId');
      await _client.from('users').delete().eq('id', guruId).eq('role', 'guru');
      print('✅ [Guru] Guru deleted successfully');
      return true;
    } catch (e) {
      print('❌ [Guru] Error deleting guru: $e');
      return false;
    }
  }

  static Future<String?> resetGuruPassword(String guruId) async {
    try {
      print('🔐 [Guru] Resetting password for guru: $guruId');
      final passwordHash = generateDefaultGuruPasswordHash();
      await _client
          .from('users')
          .update({'password_hash': passwordHash})
          .eq('id', guruId)
          .eq('role', 'guru');
      print('✅ [Guru] Password reset successfully');
      return _defaultGuruPassword;
    } catch (e) {
      print('❌ [Guru] Error resetting password: $e');
      return null;
    }
  }

  // ==================== GURU ROLES MANAGEMENT ====================

  static Future<List<GuruRole>> getGuruRolesByYearAndGuru(String guruId, String tahunPelajaran) async {
    try {
      print('📋 [GuruRoles] Getting roles for guru: $guruId, year: $tahunPelajaran');
      final data = await _client
          .from('guru_roles')
          .select()
          .eq('guru_id', guruId)
          .eq('tahun_pelajaran', tahunPelajaran);
      if (data == null) return [];
      if (data is! List) return [];
      print('✅ [GuruRoles] Found ${data.length} roles');
      return data.map((m) {
        try {
          return GuruRole.fromMap(m as Map<String, dynamic>, m['id'] ?? '');
        } catch (e) {
          print('⚠️ Error parsing role: $e');
          return null;
        }
      }).whereType<GuruRole>().toList();
    } catch (e) {
      print('❌ [GuruRoles] Error getting roles: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getAllWaliAssignmentsByYear(String tahunPelajaran) async {
    try {
      final data = await _client
          .from('kelas_wali')
          .select('*, guru_id, kelas_tahun(tahun_pelajaran, kelas(nama_kelas))')
          .eq('kelas_tahun.tahun_pelajaran', tahunPelajaran);
      return List<Map<String, dynamic>>.from(data as List);
    } catch (e) {
      print('❌ Error getting all wali assignments: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getAllBKAssignmentsByYear(String tahunPelajaran) async {
    try {
      final data = await _client
          .from('kelas_bk')
          .select('*, guru_id, kelas_tahun(tahun_pelajaran, kelas(nama_kelas))')
          .eq('kelas_tahun.tahun_pelajaran', tahunPelajaran);
      return List<Map<String, dynamic>>.from(data as List);
    } catch (e) {
      print('❌ Error getting all BK assignments: $e');
      return [];
    }
  }

  static Future<List<GuruRole>> getAllGuruRolesByYear(String tahunPelajaran) async {
    try {
      print('📋 [GuruRoles] Getting all roles for year: $tahunPelajaran');
      final data = await _client
          .from('guru_roles')
          .select()
          .eq('tahun_pelajaran', tahunPelajaran);
      if (data == null || data.isEmpty) return [];
      return (data as List)
          .map((m) => GuruRole.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('❌ [GuruRoles] Error getting all roles: $e');
      return [];
    }
  }

  // ==================== STUDENTS ====================

  static Future<List<Student>> getStudents() async {
    try {
      print('📚 [SupabaseService] Fetching students...');
      final data = await _client
          .from('students')
          .select()
          .order('nama_lengkap') as List<dynamic>;
      print('📚 [SupabaseService] Fetched ${data.length} students');
      return data
          .map((m) => Student.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('❌ Error getting students: $e');
      return [];
    }
  }

  static Future<List<Student>> getStudentsByYear(String tahunPelajaran) async {
    try {
      print('📚 [SupabaseService] Fetching students for year $tahunPelajaran...');
      final data = await _client
          .from('students')
          .select()
          .eq('tahun_pelajaran', tahunPelajaran)
          .order('nama_lengkap') as List<dynamic>;
      print('📚 [SupabaseService] Fetched ${data.length} students for $tahunPelajaran');
      return data
          .map((m) => Student.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('❌ Error getting students by year: $e');
      return [];
    }
  }

  static Future<Student?> getStudentByNisn(String nisn) async {
    try {
      final data = await _client
          .from('students')
          .select()
          .eq('nisn', nisn)
          .single();
      return Student.fromMap(data as Map<String, dynamic>, data['id']);
    } catch (e) {
      return null;
    }
  }

  static Future<Student?> getStudentById(String id) async {
    try {
      final data = await _client
          .from('students')
          .select()
          .eq('id', id)
          .single();
      return Student.fromMap(data as Map<String, dynamic>, data['id']);
    } catch (e) {
      return null;
    }
  }

  static Future<List<Student>> getAllStudents() async {
    try {
      final data = await _client
          .from('students')
          .select()
          .order('nama_lengkap');
      return (data as List)
          .map((item) => Student.fromMap(item as Map<String, dynamic>, item['id']))
          .toList();
    } catch (e) {
      print('❌ Error getting all students: $e');
      return [];
    }
  }

  static Future<bool> insertStudent({
    required String nisn,
    required String namaLengkap,
    required String kelas,
    String? tahunPelajaran,
    String? jenisKelamin,
    int? nomorAbsen,
    DateTime? tanggalLahir,
    String? alamat,
    String? namaWali,
    String? noTeleponWali,
    String? guruWaliId,
    String? tempatLahir,
    String? noTelepon,
    String? tempatTinggal,
  }) async {
    try {
      Map<String, dynamic> insertData = {
        'nisn': nisn,
        'nama_lengkap': namaLengkap,
        'kelas': kelas,
      };
      if (tahunPelajaran != null) insertData['tahun_pelajaran'] = tahunPelajaran;
      if (jenisKelamin != null) insertData['jenis_kelamin'] = jenisKelamin;
      if (nomorAbsen != null) insertData['nomor_absen'] = nomorAbsen;
      if (tanggalLahir != null) insertData['tanggal_lahir'] = tanggalLahir.toIso8601String();
      if (alamat != null) insertData['alamat'] = alamat;
      if (namaWali != null) insertData['nama_wali'] = namaWali;
      if (noTeleponWali != null) insertData['no_telepon_wali'] = noTeleponWali;
      if (tempatLahir != null) insertData['tempat_lahir'] = tempatLahir;
      if (noTelepon != null) insertData['no_telepon'] = noTelepon;
      if (tempatTinggal != null) insertData['tempat_tinggal'] = tempatTinggal;

      await _client.from('students').insert(insertData);
      print('✅ Student added: $nisn - $namaLengkap');
      return true;
    } catch (e) {
      print('❌ Error adding student: $e');
      return false;
    }
  }

  static Future<bool> updateStudent(
    String id, {
    required String namaLengkap,
    required String kelas,
    String? tahunPelajaran,
    String? jenisKelamin,
    int? nomorAbsen,
    DateTime? tanggalLahir,
    String? alamat,
    String? namaWali,
    String? noTeleponWali,
    String? guruWaliId,
    String? tempatLahir,
    String? noTelepon,
    String? tempatTinggal,
  }) async {
    try {
      Map<String, dynamic> updateData = {
        'nama_lengkap': namaLengkap,
        'kelas': kelas,
      };
      if (tahunPelajaran != null) updateData['tahun_pelajaran'] = tahunPelajaran;
      if (jenisKelamin != null) updateData['jenis_kelamin'] = jenisKelamin;
      if (nomorAbsen != null) updateData['nomor_absen'] = nomorAbsen;
      if (tanggalLahir != null) updateData['tanggal_lahir'] = tanggalLahir.toIso8601String();
      if (alamat != null) updateData['alamat'] = alamat;
      if (namaWali != null) updateData['nama_wali'] = namaWali;
      if (noTeleponWali != null) updateData['no_telepon_wali'] = noTeleponWali;
      if (tempatLahir != null) updateData['tempat_lahir'] = tempatLahir;
      if (noTelepon != null) updateData['no_telepon'] = noTelepon;
      if (tempatTinggal != null) updateData['tempat_tinggal'] = tempatTinggal;

      await _client.from('students').update(updateData).eq('id', id);
      print('✅ Student updated: $namaLengkap');
      return true;
    } catch (e) {
      print('❌ Error updating student: $e');
      return false;
    }
  }

  static Future<bool> deleteStudent(String id) async {
    try {
      await _client.from('students').delete().eq('id', id);
      return true;
    } catch (e) {
      print('Error deleting student: $e');
      return false;
    }
  }

  // ==================== VIOLATIONS ====================

  static Future<List<Violation>> getViolations() async {
    try {
      print('🚨 [SupabaseService] Fetching violations...');
      final data = await _client
          .from('violations')
          .select()
          .order('tanggal_pelanggaran', ascending: false) as List<dynamic>;
      print('🚨 [SupabaseService] Fetched ${data.length} violations');
      return data
          .map((m) => Violation.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('❌ Error getting violations: $e');
      return [];
    }
  }

  static Future<List<Violation>> getViolationsByStudentId(String studentId) async {
    try {
      final data = await _client
          .from('violations')
          .select()
          .eq('student_id', studentId)
          .order('tanggal_pelanggaran', ascending: false);
      return (data as List)
          .map((m) => Violation.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('Error getting violations by student: $e');
      return [];
    }
  }

  static Future<bool> insertViolation({
    required String studentId,
    required String jenisPerlanggaran,
    String? deskripsi,
    String? tingkatBerat,
    required int skorPerlanggaran,
    required DateTime tanggalPerlanggaran,
    String? tempatKejadian,
    required String guruInputId,
  }) async {
    try {
      await _client.from('violations').insert({
        'student_id': studentId,
        'jenis_pelanggaran': jenisPerlanggaran,
        'deskripsi': deskripsi,
        'tingkat_berat': tingkatBerat,
        'skor_pelanggaran': skorPerlanggaran,
        'tanggal_pelanggaran': tanggalPerlanggaran.toIso8601String(),
        'tempat_kejadian': tempatKejadian,
        'guru_input_id': guruInputId,
        'created_at': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (e) {
      print('Error adding violation: $e');
      return false;
    }
  }

  // ==================== ACTIONS ====================

  static Future<List<ActionLog>> getActions() async {
    try {
      print('📋 [SupabaseService] Fetching actions...');
      final data = await _client
          .from('actions')
          .select()
          .order('tanggal_tindakan', ascending: false) as List<dynamic>;
      print('📋 [SupabaseService] Fetched ${data.length} actions');
      return data
          .map((m) => ActionLog.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('❌ Error getting actions: $e');
      return [];
    }
  }

  static Future<List<ActionLog>> getActionsByViolationId(String violationId) async {
    try {
      final data = await _client
          .from('actions')
          .select()
          .eq('violation_id', violationId)
          .order('tanggal_tindakan', ascending: false);
      return (data as List)
          .map((m) => ActionLog.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('Error getting actions by violation: $e');
      return [];
    }
  }

  static Future<bool> insertAction({
    required String violationId,
    required String jenisTindakan,
    String? deskripsi,
    required DateTime tanggalTindakan,
    required String guruBkId,
  }) async {
    try {
      await _client.from('actions').insert({
        'violation_id': violationId,
        'jenis_tindakan': jenisTindakan,
        'deskripsi': deskripsi,
        'tanggal_tindakan': tanggalTindakan.toIso8601String(),
        'guru_bk_id': guruBkId,
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (e) {
      print('Error adding action: $e');
      return false;
    }
  }

  static Future<bool> updateActionStatus(String id, String status) async {
    try {
      print('🔄 [SupabaseService] Updating action $id status to: $status');
      const validStatuses = ['pending', 'approved', 'rejected'];
      if (!validStatuses.contains(status)) {
        print('❌ [SupabaseService] Invalid status: $status');
        return false;
      }
      await _client.from('actions').update({
        'status': status,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', id);
      print('✅ [SupabaseService] Action status updated successfully to: $status');
      return true;
    } catch (e) {
      print('❌ Error updating action status: $e');
      return false;
    }
  }

  static Future<bool> deleteAction(String id) async {
    try {
      await _client.from('actions').delete().eq('id', id);
      return true;
    } catch (e) {
      print('Error deleting action: $e');
      return false;
    }
  }

  static Future<bool> deleteViolation(String violationId) async {
    try {
      print('🗑️ [SupabaseService] Deleting violation: $violationId');
      try {
        await _client.from('actions').delete().eq('violation_id', violationId);
        print('✅ Actions deleted for violation: $violationId');
      } catch (e) {
        print('⚠️ Error deleting actions: $e');
      }
      await _client.from('violations').delete().eq('id', violationId);
      print('✅ Violation deleted successfully');
      return true;
    } catch (e) {
      print('❌ Error deleting violation: $e');
      return false;
    }
  }

  // ==================== KELAS & WALI MANAGEMENT (legacy) ====================

  static Future<List<Map<String, dynamic>>> getKelasWithWali() async {
    try {
      final data = await _client
          .from('kelas_wali')
          .select('*, users(id, nama, email)')
          .order('kelas');
      return (data as List).map((item) {
        return {
          'id': item['id'],
          'kelas': item['kelas'],
          'guru_wali_id': item['guru_wali_id'],
          'guru_wali_nama': item['users'] != null ? item['users']['nama'] : 'Unknown',
          'tahun_pelajaran': item['tahun_pelajaran'],
        };
      }).toList();
    } catch (e) {
      print('Error getting kelas with wali: $e');
      return [];
    }
  }

  static Future<List<user_models.AppUser>> getGuruWali() async {
    try {
      final data = await _client
          .from('users')
          .select()
          .eq('role', 'guru')
          .neq('tipe_guru', 'mapel')
          .order('nama');
      return (data as List)
          .map((m) => user_models.AppUser.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('Error getting guru wali: $e');
      return [];
    }
  }

  static Future<bool> insertKelasWali({
    required String kelas,
    required String guruWaliId,
    String? tahunPelajaran,
  }) async {
    try {
      await _client.from('kelas_wali').insert({
        'kelas': kelas,
        'guru_wali_id': guruWaliId,
        'tahun_pelajaran': tahunPelajaran ?? '2024/2025',
        'created_at': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (e) {
      print('Error inserting kelas wali: $e');
      return false;
    }
  }

  static Future<bool> updateKelasWali({
    required String id,
    required String kelas,
    required String guruWaliId,
    String? tahunPelajaran,
  }) async {
    try {
      await _client.from('kelas_wali').update({
        'kelas': kelas,
        'guru_wali_id': guruWaliId,
        'tahun_pelajaran': tahunPelajaran ?? '2024/2025',
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', id);
      return true;
    } catch (e) {
      print('Error updating kelas wali: $e');
      return false;
    }
  }

  static Future<bool> deleteKelasWali(String id) async {
    try {
      await _client.from('kelas_wali').delete().eq('id', id);
      return true;
    } catch (e) {
      print('Error deleting kelas wali: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>?> getGuruWaliForKelas(String kelas) async {
    try {
      final data = await _client
          .from('kelas_wali')
          .select('*, users(id, nama, email)')
          .eq('kelas', kelas)
          .maybeSingle();
      if (data != null && data['users'] != null) {
        return {
          'id': data['users']['id'],
          'nama': data['users']['nama'],
          'email': data['users']['email'],
        };
      }
      return null;
    } catch (e) {
      print('Error getting guru wali for kelas: $e');
      return null;
    }
  }

  static Future<List<String>> getAvailableKelas() async {
    try {
      final data = await _client
          .from('kelas_wali')
          .select('kelas')
          .order('kelas');
      return (data as List)
          .map((item) => item['kelas'] as String)
          .toList();
    } catch (e) {
      print('Error getting available kelas: $e');
      return [];
    }
  }

  // ==================== AGGREGATED DATA ====================

  static Future<int> getTotalScoreByStudentId(String studentId) async {
    try {
      final violations = await getViolationsByStudentId(studentId);
      return violations.fold<int>(0, (sum, v) => sum + v.skorPerlanggaran);
    } catch (e) {
      return 0;
    }
  }

  // ==================== GURU WITH ROLES ====================

  static Future<Map<String, dynamic>> getGuruWithRoles(String tahunAjar) async {
    try {
      final response = await _client
          .from('v_guru_aktif_tahun_ajar')
          .select()
          .eq('current_tahun_ajar', tahunAjar);
      return Map.fromIterable(
        response as List,
        key: (item) => item['id'],
        value: (item) => item,
      );
    } catch (e) {
      print('Error getting guru with roles: $e');
      return {};
    }
  }

  // ==================== LOGIN SESSIONS ====================

  static Future<bool> logLoginSession(
    String guruId,
    String tahunAjar,
    String? sessionToken,
  ) async {
    try {
      await _client
          .from('login_sessions')
          .insert({
            'guru_id': guruId,
            'tahun_pelajaran': tahunAjar,
            'session_token': sessionToken,
            'login_at': DateTime.now().toIso8601String(),
          });
      return true;
    } on PostgrestException catch (e) {
      if (e.code == '23503') {
        print('[WARNING] [LoginSession] FK constraint error for user $guruId');
        return true;
      }
      print('Error logging login session: $e');
      return false;
    } catch (e) {
      print('Error logging login session: $e');
      return false;
    }
  }

  static Future<bool> logLogoutSession(String guruId) async {
    try {
      await _client
          .from('login_sessions')
          .update({'logout_at': DateTime.now().toIso8601String()})
          .eq('guru_id', guruId)
          .not('is', 'logout_at', null)
          .order('login_at', ascending: false)
          .limit(1);
      return true;
    } catch (e) {
      print('Error logging logout session: $e');
      return false;
    }
  }

  // ==================== AUDIT LOG ====================

  static Future<bool> logAuditTrail({
    required String userId,
    required String action,
    required String tableName,
    String? recordId,
    Map<String, dynamic>? oldValues,
    Map<String, dynamic>? newValues,
    String? tahunAjar,
  }) async {
    try {
      await _client
          .from('audit_log')
          .insert({
            'user_id': userId,
            'action': action,
            'table_name': tableName,
            'record_id': recordId,
            'old_values': oldValues != null ? jsonEncode(oldValues) : null,
            'new_values': newValues != null ? jsonEncode(newValues) : null,
            'tahun_pelajaran': tahunAjar,
            'created_at': DateTime.now().toIso8601String(),
          });
      return true;
    } on PostgrestException catch (e) {
      if (e.code == '23503') {
        print('[WARNING] [AuditLog] FK constraint error for user $userId');
        return true;
      }
      print('Error logging audit trail: $e');
      return false;
    } catch (e) {
      print('Error logging audit trail: $e');
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> getAuditLogHistory({
    String? userId,
    String? action,
    int limit = 50,
  }) async {
    try {
      var query = _client.from('audit_log').select();
      if (userId != null) query = query.eq('user_id', userId);
      if (action != null) query = query.eq('action', action);
      final response = await query
          .order('created_at', ascending: false)
          .limit(limit);
      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      print('Error getting audit log history: $e');
      return [];
    }
  }

  // ==================== YEAR UPDATE ====================

  static Future<bool> updateCurrentTahunAjar(String guruId, String tahunAjar) async {
    try {
      print('📝 [SupabaseService] Updating tahun ajar for user: $guruId to $tahunAjar');
      await _client
          .from('users')
          .update({'current_tahun_ajar': tahunAjar})
          .eq('id', guruId);
      print('✅ [SupabaseService] Updated tahun ajar successfully');
      return true;
    } catch (e) {
      print('❌ [SupabaseService] Error updating current tahun ajar: $e');
      return false;
    }
  }

  // ==================== OPERATOR PROFILE METHODS ====================

  static Future<bool> updateUserEmail(String userId, String newEmail) async {
    try {
      print('🔄 [SupabaseService] Updating email for user: $userId');
      await _client.from('users').update({
        'email': newEmail.toLowerCase().trim(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
      print('✅ [SupabaseService] Email updated successfully');
      return true;
    } catch (e) {
      print('❌ [SupabaseService] updateUserEmail ERROR: $e');
      throw Exception('Gagal mengubah email: $e');
    }
  }

  static Future<bool> updateUserPassword(
    String userId,
    String oldPasswordHash,
    String newPasswordHash,
  ) async {
    try {
      print('🔄 [SupabaseService] Updating password for user: $userId');

      // Verify old password
      final response = await _client
          .from('users')
          .select('password_hash')
          .eq('id', userId)
          .single();

      final storedHash = response['password_hash'];
      if (storedHash != oldPasswordHash) {
        print('❌ [SupabaseService] Old password hash mismatch');
        return false;
      }

      await _client.from('users').update({
        'password_hash': newPasswordHash,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);

      print('✅ [SupabaseService] Password updated successfully');
      return true;
    } catch (e) {
      print('❌ [SupabaseService] updateUserPassword ERROR: $e');
      throw Exception('Gagal mengubah password: $e');
    }
  }

  // ==================== SYNC KELAS ====================

  static Future<List<String>> syncKelasFromStudents() async {
    try {
      print('🔄 [SupabaseService] Syncing kelas from students data');
      final studentsData = await _client
          .from('students')
          .select('kelas')
          .not('is', 'kelas', null);
      final uniqueKelas = <String>{};
      for (final item in studentsData as List) {
        final kelas = item['kelas'] as String?;
        if (kelas != null && kelas.isNotEmpty) uniqueKelas.add(kelas);
      }
      print('📍 [SupabaseService] Found ${uniqueKelas.length} unique kelas from students');
      final existingKelas = await getAllKelas();
      final existingNames = existingKelas.map((k) => k.namaKelas).toSet();
      final newKelas = uniqueKelas.difference(existingNames);
      print('✨ [SupabaseService] New kelas to create: $newKelas');
      final createdKelasIds = <String>[];
      for (final namaKelas in newKelas) {
        try {
          final kelasId = const Uuid().v4();
          final now = DateTime.now().toIso8601String();
          await _client.from('kelas').insert({
            'id': kelasId,
            'nama_kelas': namaKelas,
            'created_at': now,
            'updated_at': now,
          });
          createdKelasIds.add(kelasId);
          print('✅ [SupabaseService] Created kelas: $namaKelas');
        } catch (e) {
          print('⚠️  [SupabaseService] Error creating kelas $namaKelas: $e');
        }
      }
      print('✅ [SupabaseService] Sync completed. Created ${createdKelasIds.length} new kelas');
      return createdKelasIds;
    } catch (e) {
      print('❌ [SupabaseService] syncKelasFromStudents ERROR: $e');
      throw Exception('Gagal sinkronisasi kelas: $e');
    }
  }

  // ==================== TAHUN AJARAN MASTER ====================

  static Future<List<String>> getTahunAjaran() async {
    try {
      final response = await _client
          .from('tahun_ajaran')
          .select('tahun')
          .order('tahun', ascending: false);
      return (response as List).map((e) => e['tahun'] as String).toList();
    } catch (e) {
      print('❌ [SupabaseService] Error getTahunAjaran: $e');
      return ['2024/2025'];
    }
  }

  static Future<bool> addTahunAjaran(String tahun) async {
    try {
      await _client.from('tahun_ajaran').insert({
        'tahun': tahun,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (e) {
      print('❌ [SupabaseService] Error addTahunAjaran: $e');
      return false;
    }
  }

  static Future<bool> deleteTahunAjaran(String tahun) async {
    try {
      await _client.from('tahun_ajaran').delete().eq('tahun', tahun);
      return true;
    } catch (e) {
      print('❌ [SupabaseService] Error deleteTahunAjaran: $e');
      return false;
    }
  }

  // ==================== GURU ROLES HISTORY ====================

  static Future<List<Map<String, dynamic>>> getGuruRolesHistory({
    String? guruId,
    int limit = 100,
  }) async {
    try {
      if (guruId != null) {
        final response = await _client
            .from('guru_roles_history')
            .select('*, guru:guru_id(nama, email), changer:changed_by(nama)')
            .eq('guru_id', guruId)
            .order('changed_at', ascending: false)
            .limit(limit);
        return List<Map<String, dynamic>>.from(response as List);
      } else {
        final response = await _client
            .from('guru_roles_history')
            .select('*, guru:guru_id(nama, email), changer:changed_by(nama)')
            .order('changed_at', ascending: false)
            .limit(limit);
        return List<Map<String, dynamic>>.from(response as List);
      }
    } catch (e) {
      print('❌ [SupabaseService] Error getting guru roles history: $e');
      return [];
    }
  }

  // ==================== GURU ROLES CRUD WITH HISTORY ====================

  static Future<GuruRole?> assignGuruRole({
    required String guruId,
    required String role,
    required String tahunPelajaran,
    String? kelasAssigned,
    String? changedBy,
  }) async {
    try {
      print('➕ [GuruRoles] Assigning role "$role" to guru: $guruId');
      final roleId = const Uuid().v4();
      await _client.from('guru_roles').insert({
        'id': roleId,
        'guru_id': guruId,
        'tahun_pelajaran': tahunPelajaran,
        'role': role,
        'kelas_assigned': kelasAssigned,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });

      try {
        final historyData = {
          'id': const Uuid().v4(),
          'guru_id': guruId,
          'tahun_pelajaran': tahunPelajaran,
          'role': role,
          'kelas_new': kelasAssigned,
          'action': 'assign',
          'changed_at': DateTime.now().toIso8601String(),
        };
        if (changedBy != null && changedBy.isNotEmpty) {
          historyData['changed_by'] = changedBy;
        }
        await _client.from('guru_roles_history').insert(historyData);
      } catch (e) {
        print('⚠️ [GuruRoles] Warning: Could not log history: $e');
      }

      print('✅ [GuruRoles] Role "$role" assigned successfully');
      return GuruRole(
        id: roleId,
        guruId: guruId,
        tahunPelajaran: tahunPelajaran,
        role: role,
        kelasAssigned: kelasAssigned,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    } catch (e) {
      print('❌ [GuruRoles] Error assigning role: $e');
      rethrow;
    }
  }

  static Future<bool> updateGuruRole(
    String roleId, {
    String? kelasAssigned,
    String? changedBy,
  }) async {
    try {
      print('🔄 [GuruRoles] Updating role: $roleId');
      final oldData = await _client
          .from('guru_roles')
          .select()
          .eq('id', roleId)
          .single();
      final oldKelas = oldData['kelas_assigned'];

      await _client.from('guru_roles').update({
        'kelas_assigned': kelasAssigned,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', roleId);

      try {
        final historyData = {
          'id': const Uuid().v4(),
          'guru_id': oldData['guru_id'],
          'tahun_pelajaran': oldData['tahun_pelajaran'],
          'role': oldData['role'],
          'kelas_old': oldKelas,
          'kelas_new': kelasAssigned,
          'action': 'update',
          'changed_at': DateTime.now().toIso8601String(),
        };
        if (changedBy != null && changedBy.isNotEmpty) {
          historyData['changed_by'] = changedBy;
        }
        await _client.from('guru_roles_history').insert(historyData);
      } catch (e) {
        print('⚠️ [GuruRoles] Warning: Could not log history: $e');
      }

      print('✅ [GuruRoles] Role updated successfully');
      return true;
    } catch (e) {
      print('❌ [GuruRoles] Error updating role: $e');
      return false;
    }
  }

  static Future<bool> deleteGuruRole(String roleId, {String? changedBy}) async {
    try {
      print('🗑️  [GuruRoles] Deleting role: $roleId');
      final oldData = await _client
          .from('guru_roles')
          .select()
          .eq('id', roleId)
          .single();

      final guruId = oldData['guru_id'];
      final tahunPelajaran = oldData['tahun_pelajaran'];
      final role = oldData['role'];
      final kelasAssigned = oldData['kelas_assigned'];

      // Hapus class assignments jika ada
      if (role == 'wali_kelas' && kelasAssigned != null) {
        try {
          final kelasTahunData = await _client
              .from('kelas_tahun')
              .select('id')
              .eq('tahun_pelajaran', tahunPelajaran)
              .inFilter('kelas_id',
                  (await _client.from('kelas').select('id').eq('nama_kelas', kelasAssigned))
                      .map((k) => k['id']).toList());
          if (kelasTahunData.isNotEmpty) {
            final kelasTahunId = kelasTahunData[0]['id'];
            final waliData = await _client
                .from('kelas_wali')
                .select('id')
                .eq('kelas_tahun_id', kelasTahunId)
                .eq('guru_id', guruId);
            for (final wali in waliData) {
              await _client.from('kelas_wali').delete().eq('id', wali['id']);
            }
          }
        } catch (e) {
          print('⚠️ [GuruRoles] Warning: Could not remove wali assignment: $e');
        }
      }

      if (role == 'bk' && kelasAssigned != null) {
        try {
          final kelasTahunData = await _client
              .from('kelas_tahun')
              .select('id')
              .eq('tahun_pelajaran', tahunPelajaran)
              .inFilter('kelas_id',
                  (await _client.from('kelas').select('id').eq('nama_kelas', kelasAssigned))
                      .map((k) => k['id']).toList());
          if (kelasTahunData.isNotEmpty) {
            final kelasTahunId = kelasTahunData[0]['id'];
            final bkData = await _client
                .from('kelas_bk')
                .select('id')
                .eq('kelas_tahun_id', kelasTahunId)
                .eq('guru_id', guruId);
            for (final bk in bkData) {
              await _client.from('kelas_bk').delete().eq('id', bk['id']);
            }
          }
        } catch (e) {
          print('⚠️ [GuruRoles] Warning: Could not remove BK assignment: $e');
        }
      }

      await _client.from('guru_roles').delete().eq('id', roleId);

      try {
        final historyData = {
          'id': const Uuid().v4(),
          'guru_id': guruId,
          'tahun_pelajaran': tahunPelajaran,
          'role': role,
          'kelas_old': kelasAssigned,
          'action': 'remove',
          'changed_at': DateTime.now().toIso8601String(),
        };
        if (changedBy != null && changedBy.isNotEmpty) {
          historyData['changed_by'] = changedBy;
        }
        await _client.from('guru_roles_history').insert(historyData);
      } catch (e) {
        print('⚠️ [GuruRoles] Warning: Could not log history: $e');
      }

      print('✅ [GuruRoles] Role and assignments deleted successfully');
      return true;
    } catch (e) {
      print('❌ [GuruRoles] Error deleting role: $e');
      return false;
    }
  }

  // ==================== BULK UPDATE SISWA ====================

  static Future<int> updateBulkStudentTahunPelajaran(List<String> studentIds, String tahunPelajaran) async {
    try {
      print('📚 [BulkUpdate] Updating ${studentIds.length} students to year $tahunPelajaran');
      final response = await _client
          .from('students')
          .update({'tahun_pelajaran': tahunPelajaran})
          .inFilter('id', studentIds);
      final count = response is List ? response.length : studentIds.length;
      print('✅ [BulkUpdate] Updated $count students to year $tahunPelajaran');
      return count;
    } catch (e) {
      print('❌ [BulkUpdate] Error updating students: $e');
      return 0;
    }
  }

  static Future<int> updateBulkStudentClass(List<String> studentIds, String kelas) async {
    try {
      print('📚 [BulkUpdate] Updating ${studentIds.length} students to class $kelas');
      final response = await _client
          .from('students')
          .update({'kelas': kelas})
          .inFilter('id', studentIds);
      final count = response is List ? response.length : studentIds.length;
      print('✅ [BulkUpdate] Updated $count students to class $kelas');
      return count;
    } catch (e) {
      print('❌ [BulkUpdate] Error updating student classes: $e');
      return 0;
    }
  }

  static Future<bool> createGuruRole(String guruId, String tahunPelajaran, String role, String? kelasAssigned) async {
    try {
      final existingRoles = await _client
          .from('guru_roles')
          .select()
          .eq('guru_id', guruId)
          .eq('tahun_pelajaran', tahunPelajaran)
          .eq('role', role);
      if (existingRoles.isNotEmpty) {
        print('ℹ️ [SupabaseService] Role already exists for guru $guruId in $tahunPelajaran as $role');
        return false;
      }

      final id = const Uuid().v4();
      await _client.from('guru_roles').insert({
        'id': id,
        'guru_id': guruId,
        'tahun_pelajaran': tahunPelajaran,
        'role': role,
        'kelas_assigned': kelasAssigned,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });

      try {
        await _client.from('guru_roles_history').insert({
          'id': const Uuid().v4(),
          'guru_id': guruId,
          'tahun_pelajaran': tahunPelajaran,
          'role': role,
          'kelas_new': kelasAssigned,
          'action': 'assign',
          'changed_at': DateTime.now().toIso8601String(),
        });
      } catch (e) {
        print('⚠️ [SupabaseService] Warning: Could not log history: $e');
      }

      return true;
    } catch (e) {
      print('❌ [SupabaseService] Error creating guru role: $e');
      return false;
    }
  }

  // ==================== PRESTASI MANAGEMENT ====================

  static Future<List<Map<String, dynamic>>> getPrestasiByStudentId(String siswaId) async {
    try {
      final response = await _client
          .from('prestasi')
          .select('*, guru:guru_id(id, nama)')
          .eq('siswa_id', siswaId)
          .order('tanggal_prestasi', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('❌ [SupabaseService] Error getting prestasi: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getPrestasiByYear(String tahunPelajaran) async {
    try {
      final response = await _client
          .from('prestasi')
          .select('*, guru:guru_id(id, nama), siswa:siswa_id(id, nama_lengkap, kelas)')
          .eq('tahun_pelajaran', tahunPelajaran)
          .order('tanggal_prestasi', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('❌ [SupabaseService] Error getting prestasi by year: $e');
      return [];
    }
  }

  static Future<bool> addPrestasi({
    required String siswaId,
    required String guruId,
    required String namaPrestasi,
    required String deskripsi,
    required DateTime tanggalPrestasi,
    required String tingkatPrestasi,
    String? hasilPrestasi,
    required String tahunPelajaran,
  }) async {
    try {
      final id = const Uuid().v4();
      await _client.from('prestasi').insert({
        'id': id,
        'siswa_id': siswaId,
        'guru_id': guruId,
        'nama_prestasi': namaPrestasi,
        'deskripsi': deskripsi,
        'tanggal_prestasi': tanggalPrestasi.toIso8601String(),
        'tingkat_prestasi': tingkatPrestasi,
        'hasil_prestasi': hasilPrestasi,
        'tahun_pelajaran': tahunPelajaran,
        'created_at': DateTime.now().toIso8601String(),
      });
      print('✅ [SupabaseService] Prestasi added successfully');
      return true;
    } catch (e) {
      print('❌ [SupabaseService] Error adding prestasi: $e');
      return false;
    }
  }

  static Future<bool> updatePrestasi({
    required String prestasiId,
    required String namaPrestasi,
    required String deskripsi,
    required DateTime tanggalPrestasi,
    required String tingkatPrestasi,
    String? hasilPrestasi,
  }) async {
    try {
      await _client.from('prestasi').update({
        'nama_prestasi': namaPrestasi,
        'deskripsi': deskripsi,
        'tanggal_prestasi': tanggalPrestasi.toIso8601String(),
        'tingkat_prestasi': tingkatPrestasi,
        'hasil_prestasi': hasilPrestasi,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', prestasiId);
      print('✅ [SupabaseService] Prestasi updated successfully');
      return true;
    } catch (e) {
      print('❌ [SupabaseService] Error updating prestasi: $e');
      return false;
    }
  }

  static Future<bool> deletePrestasi(String prestasiId) async {
    try {
      await _client.from('prestasi').delete().eq('id', prestasiId);
      print('✅ [SupabaseService] Prestasi deleted successfully');
      return true;
    } catch (e) {
      print('❌ [SupabaseService] Error deleting prestasi: $e');
      return false;
    }
  }

  // ==================== ORANGTUA (PARENT) ====================

  static Future<List<dynamic>> getOrangtua() async {
    try {
      final data = await _client
          .from('orangtua')
          .select()
          .order('nama');
      return data as List;
    } catch (e) {
      print('❌ [Orangtua] Error getting orangtua: $e');
      return [];
    }
  }

  static Future<bool> addOrangtua({
    required String nama,
    required String email,
    String? phone,
    String? address,
    String? pekerjaan,
    String? hubunganDenganSiswa,
    required String createdBy,
  }) async {
    try {
      print('➕ [Orangtua] Adding new orangtua: $nama');
      if (createdBy.isEmpty) {
        print('❌ [Orangtua] Error: ID operator/admin tidak valid.');
        return false;
      }

      const uuid = Uuid();
      final id = uuid.v4();

      await _client.from('orangtua').insert({
        'id': id,
        'nama': nama,
        'email': email,
        'phone': phone,
        'address': address,
        'pekerjaan': pekerjaan,
        'hubungan_dengan_siswa': hubunganDenganSiswa ?? 'Orang Tua',
        'created_by': createdBy,
        'created_at': DateTime.now().toIso8601String(),
      });

      print('✅ [Orangtua] Orangtua added successfully');
      return true;
    } catch (e) {
      print('❌ [Orangtua] Error adding orangtua: $e');
      return false;
    }
  }

  static Future<bool> updateOrangtua({
    required String orangtuaId,
    required String nama,
    String? phone,
    String? address,
    String? pekerjaan,
    String? hubunganDenganSiswa,
  }) async {
    try {
      print('🔄 [Orangtua] Updating orangtua: $orangtuaId');
      await _client.from('orangtua').update({
        'nama': nama,
        'phone': phone,
        'address': address,
        'pekerjaan': pekerjaan,
        'hubungan_dengan_siswa': hubunganDenganSiswa,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', orangtuaId);
      print('✅ [Orangtua] Orangtua updated successfully');
      return true;
    } catch (e) {
      print('❌ [Orangtua] Error updating orangtua: $e');
      return false;
    }
  }

  static Future<bool> deleteOrangtua(String orangtuaId) async {
    try {
      print('🗑️  [Orangtua] Deleting orangtua: $orangtuaId');
      await _client.from('orangtua_siswa').delete().eq('orangtua_id', orangtuaId);
      await _client.from('orangtua').delete().eq('id', orangtuaId);
      print('✅ [Orangtua] Orangtua deleted successfully');
      return true;
    } catch (e) {
      print('❌ [Orangtua] Error deleting orangtua: $e');
      return false;
    }
  }

  static Future<bool> addOrangtuaSiswaRelation({
    required String orangtuaId,
    required String siswaId,
  }) async {
    try {
      print('➕ [Orangtua] Adding relation orangtua-siswa');
      const uuid = Uuid();
      final id = uuid.v4();
      await _client.from('orangtua_siswa').insert({
        'id': id,
        'orangtua_id': orangtuaId,
        'siswa_id': siswaId,
        'created_at': DateTime.now().toIso8601String(),
      });
      print('✅ [Orangtua] Relation added successfully');
      return true;
    } catch (e) {
      print('❌ [Orangtua] Error adding relation: $e');
      return false;
    }
  }

  static Future<List<Student>> searchStudents(String query) async {
    try {
      final response = await _client
          .from('students')
          .select()
          .or('nisn.ilike.%$query%,nama_lengkap.ilike.%$query%')
          .limit(20)
          .order('nama_lengkap');
      return (response as List)
          .map((m) => Student.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('❌ [SupabaseService] Error searching students: $e');
      return [];
    }
  }

  static Future<List<Student>> getSiswaByOrangtua(String orangtuaId) async {
    try {
      final data = await _client
          .from('orangtua_siswa')
          .select('siswa_id')
          .eq('orangtua_id', orangtuaId);
      if ((data as List).isEmpty) return [];
      final siswaIds = (data as List).map((e) => e['siswa_id'] as String).toList();
      final siswaData = await _client
          .from('siswa')
          .select()
          .inFilter('id', siswaIds);
      return (siswaData as List)
          .map((m) => Student.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('❌ [Orangtua] Error getting siswa: $e');
      return [];
    }
  }

  static Future<bool> removeOrangtuaSiswaRelation({
    required String orangtuaId,
    required String siswaId,
  }) async {
    try {
      print('➖ [Orangtua] Removing relation orangtua-siswa');
      await _client.from('orangtua_siswa')
          .delete()
          .eq('orangtua_id', orangtuaId)
          .eq('siswa_id', siswaId);
      print('✅ [Orangtua] Relation removed successfully');
      return true;
    } catch (e) {
      print('❌ [Orangtua] Error removing relation: $e');
      return false;
    }
  }
}
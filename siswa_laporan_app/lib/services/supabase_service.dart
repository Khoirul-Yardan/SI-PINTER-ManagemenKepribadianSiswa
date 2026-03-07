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

  // ===== HARDCODED OPERATOR ACCOUNT =====
  static const String _operatorEmail = 'operator@sekolah.com';
  static String _operatorPasswordHash = '448296e3138d4843057574ba9fbd21829f1f6d40891ce89664608ce55005a7ef';

  /// Sign in dengan email dan password (check dari database, bukan Supabase Auth)
  static Future<user_models.AppUser?> signIn(
    String email,
    String password,
  ) async {
    try {
      print('🔐 [SupabaseService] signIn() - Email: $email');
      
      // Convert email ke lowercase
      String emailLower = email.toLowerCase().trim();
      print('🔐 [SupabaseService] Email (normalized): $emailLower');
      
      // Hash password dengan SHA256
      String hashedPassword = sha256.convert(utf8.encode(password)).toString();
      print('🔐 [SupabaseService] Password hashed: $hashedPassword');
      print('🔐 [SupabaseService] Password length: ${password.length} chars, MD5: ${hashedPassword.substring(0, 16)}...');
      
      // ===== CHECK HARDCODED OPERATOR =====
      if (emailLower == _operatorEmail) {
        print('🔐 [SupabaseService] Checking hardcoded OPERATOR account');
        if (hashedPassword == _operatorPasswordHash) {
          print('✅ [SupabaseService] OPERATOR Password VERIFIED!');
          final operator = user_models.AppUser(
            id: '123e4567-e89b-12d3-a456-426614174000', // Valid UUID for hardcoded operator
            email: _operatorEmail,
            nama: 'Operator Sekolah',
            role: 'operator',
            phone: '081234567890',
            currentTahunAjar: '2024/2025',
            createdAt: DateTime.now(),
          );
          print('✅ [SupabaseService] Operator user created: ${operator.email} (${operator.role})');
          return operator;
        } else {
          print('❌ [SupabaseService] OPERATOR Password MISMATCH!');
          throw Exception('Password salah untuk email: $emailLower');
        }
      }

      // ===== QUERY GURU/ADMIN FROM DATABASE =====
      print('🔐 [SupabaseService] Querying database for email: $emailLower');
      
      final response = await _client
          .from('users')
          .select()
          .eq('email', emailLower)
          .maybeSingle();
      
      print('🔐 [SupabaseService] Database response: $response');
      
      // Check if user found
      if (response == null) {
        print('❌ [SupabaseService] User NOT found for email: $emailLower');
        throw Exception('User dengan email "$emailLower" tidak ditemukan');
      }
      
      print('✅ [SupabaseService] User FOUND: ${response['email']}');
      print('🔐 [SupabaseService] User role: ${response['role']}');
      print('🔐 [SupabaseService] User ID: ${response['id']}');
      
      // Get stored password hash
      String? storedHash = response['password_hash'];
      print('🔐 [SupabaseService] Stored hash from DB: $storedHash');
      print('🔐 [SupabaseService] Input hash: $hashedPassword');
      print('🔐 [SupabaseService] Hash match: ${storedHash == hashedPassword}');
      
      // Verify password
      if (storedHash == null || storedHash.isEmpty) {
        print('❌ [SupabaseService] Password hash NULL or empty in database!');
        throw Exception('Password belum di-set untuk user ini');
      }
      
      if (storedHash != hashedPassword) {
        print('❌ [SupabaseService] Password MISMATCH!');
        print('   Expected: $storedHash (${storedHash.length} chars)');
        print('   Got: $hashedPassword (${hashedPassword.length} chars)');
        print('   First 16 chars - Expected: ${storedHash.substring(0, 16)}, Got: ${hashedPassword.substring(0, 16)}');
        throw Exception('Password salah untuk email: $emailLower');
      }
      
      print('✅ [SupabaseService] Password VERIFIED!');
      
      // Convert response to AppUser model
      final user = user_models.AppUser.fromMap(
        response as Map<String, dynamic>,
        response['id'],
      );
      print('✅ [SupabaseService] User model created: ${user.email} (${user.role})');
      
      // Log successful login
      await logLoginSession(
        user.id,
        user.currentTahunAjar,
        null, // session token
      );
      
      return user;
    } catch (e) {
      print('❌ [SupabaseService] signIn ERROR: $e');
      print('❌ [SupabaseService] Stack trace: ${StackTrace.current}');
      rethrow;
    }
  }

  /// Sign out
  static Future<void> signOut() async {
    // Sign out sudah dihandle oleh AuthProvider
    // Ini hanya placeholder untuk backward compatibility
    print('User logged out');
  }

  /// Cek user saat ini
  /// Note: Current user dikelola oleh AuthProvider, gunakan context.read<AuthProvider>().currentUser
  static user_models.AppUser? getCurrentUser() {
    return null;
  }

  // ==================== USERS (GURU & OPERATOR) ====================

  /// Ambil semua user dengan filter optional
  static Future<List<user_models.AppUser>> getUsers({
    String? role, // 'guru' atau 'operator'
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

  /// Tambah user baru LANGSUNG ke database (tanpa Supabase Auth - menghindari rate limit)
  static Future<bool> insertUser({
    required String email,
    required String nama,
    required String password,
    required String role,
    String? phone,
  }) async {
    try {
      print('➕ Menambahkan user: $email ($role)');
      
      // Generate unique ID
      final userId = const Uuid().v4();
      
      // Hash password dengan SHA256
      final hashedPassword = sha256.convert(utf8.encode(password)).toString();
      
      // Insert langsung ke users table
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

      print('✅ User "$nama" berhasil ditambahkan dengan password');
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
      
      // Hash password
      final hashedPassword = sha256.convert(utf8.encode(password)).toString();
      
      // Check apakah operator sudah ada
      final existing = await _client
          .from('users')
          .select()
          .eq('email', email)
          .maybeSingle();
      
      if (existing != null) {
        // Update existing operator
        print('🔄 Updating existing operator: $email');
        await _client.from('users').update({
          'password_hash': hashedPassword,
          'nama': nama,
          'phone': phone,
        }).eq('email', email);
      } else {
        // Create new operator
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
      
      // Fallback: create if not exists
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
      // Hapus dari tabel users saja (tidak menggunakan Supabase Auth)
      await _client.from('users').delete().eq('id', id);
      print('✓ User dengan ID $id berhasil dihapus');
      return true;
    } catch (e) {
      print('Error deleting user: $e');
      return false;
    }
  }

  /// Update info operator (nama, dll)
  static Future<bool> updateOperatorInfo({
    required String nama,
    String? phone,
    String? nickname,
    String? password,
  }) async {
    try {
      final updateData = {
        'nama': nama,
        'phone': phone,
        'updated_at': DateTime.now().toIso8601String(),
      };

      // If nickname is provided, update it (stored as email field for now)
      if (nickname != null && nickname.isNotEmpty) {
        updateData['email'] = nickname;
      }

      // If password is provided, hash and update it
      if (password != null && password.isNotEmpty) {
        final hashedPassword = sha256.convert(utf8.encode(password)).toString();
        updateData['password_hash'] = hashedPassword;
      }

      await _client
          .from('users')
          .update(updateData)
          .eq('email', 'admin')
          .eq('role', 'operator');
      return true;
    } catch (e) {
      print('Error updating operator info: $e');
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

  /// Get semua kelas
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

  /// Create kelas_tahun (link kelas ke tahun pelajaran)
  static Future<KelasTahun?> createKelasTahun(String kelasId, String tahunPelajaran) async {
    try {
      print('➕ [KelasTahun] Creating kelas_tahun for kelas: $kelasId, tahun: $tahunPelajaran');
      
      // Check if kelas_tahun already exists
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
      if (e.code == '23505') { // Duplicate key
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
      if (e.code == '23505') { // Duplicate key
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

  /// Get guru's wali assignments (which classes they are wali for)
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

  /// Hashed password "123456" untuk default guru
  static const String _defaultGuruPassword = '123456';
  static const String _defaultGuruPasswordHash = '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92';

  /// Verify bahwa password hash constant adalah correct untuk "123456"
  static String generateDefaultGuruPasswordHash() {
    final hash = sha256.convert(utf8.encode(_defaultGuruPassword)).toString();
    print('🔐 [SupabaseService] Generated hash for "123456": $hash');
    if (hash != _defaultGuruPasswordHash) {
      print('⚠️  [SupabaseService] WARNING: Hash MISMATCH!');
      print('   Expected: $_defaultGuruPasswordHash');
      print('   Got: $hash');
      print('   → Using generated hash instead!');
    } else {
      print('✅ [SupabaseService] Hash verified: CORRECT');
    }
    return hash;
  }

  /// Create guru baru dengan password default "123456"
  static Future<user_models.AppUser?> createGuru({
    required String email,
    required String nama,
    String? phone,
    String? waliKelas,
    String role = 'guru',
  }) async {
    try {
      print('➕ [Guru] Creating new guru: $email');
      print('📝 [Guru] Nama: $nama, Phone: $phone');
      
      // Use direct SQL INSERT to bypass RLS
      final guruId = const Uuid().v4();
      print('🔑 [Guru] Generated ID: $guruId');
      
      // Get verified password hash
      final passwordHashToUse = generateDefaultGuruPasswordHash();
      
      // Prepare data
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
      
      print('📊 [Guru] Insert data: $guruData');

      // Insert guru ke database dengan password default "123456"
      await _client.from('users').insert(guruData);

      print('✅ [Guru] Guru "$nama" created successfully');
      print('   📧 Email: $email');
      print('   🆔 UUID: $guruId');
      print('   🔐 Default Password: $_defaultGuruPassword');
      print('   🔑 Hash stored: $passwordHashToUse');
      print('   👤 Role: $role');
      
      // Return created guru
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
      print('   Code: ${e.code}');
      print('   Details: ${e.details}');
      print('   Hint: ${e.hint}');
      
      // RLS policy error
      if (e.code == '42501') {
        print('🚨 [Guru] RLS POLICY ERROR - Update your Supabase RLS policies:');
        print('   Go to Supabase > Tables > users > RLS');
        print('   Update policies to allow INSERT/UPDATE/DELETE from all users');
        print('   (Authorization is validated in the app layer)');
        rethrow;
      }
      
      // Duplicate key error
      if (e.code == '23505') {
        final errorMsg = 'Email sudah terdaftar: $email';
        print('⚠️  [Guru] $errorMsg');
        throw Exception(errorMsg);
      }
      
      rethrow;
    } catch (e) {
      print('❌ [Guru] Error creating guru: $e');
      print('   Error type: ${e.runtimeType}');
      rethrow;
    }
  }

  /// Get semua guru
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

  /// Update guru info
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

  /// Delete guru
  static Future<bool> deleteGuru(String guruId) async {
    try {
      print('🗑️  [Guru] Deleting guru: $guruId');
      
      await _client.from('users').delete()
          .eq('id', guruId)
          .eq('role', 'guru');
      
      print('✅ [Guru] Guru deleted successfully');
      return true;
    } catch (e) {
      print('❌ [Guru] Error deleting guru: $e');
      return false;
    }
  }

  /// Reset password guru ke default (123456)
  static Future<String?> resetGuruPassword(String guruId) async {
    try {
      print('🔐 [Guru] Resetting password for guru: $guruId');
      
      // Verify hash yang akan digunakan
      final passwordHash = generateDefaultGuruPasswordHash();
      
      await _client
          .from('users')
          .update({'password_hash': passwordHash})
          .eq('id', guruId)
          .eq('role', 'guru');
      
      print('✅ [Guru] Password reset successfully');
      print('   🔐 New password: $_defaultGuruPassword');
      print('   🔑 Hash: $passwordHash');
      return _defaultGuruPassword;
    } catch (e) {
      print('❌ [Guru] Error resetting password: $e');
      return null;
    }
  }

  // ==================== GURU ROLES MANAGEMENT ====================

  /// Get guru roles by guru ID and tahun pelajaran
  // lib/services/supabase_service.dart - Perbaiki method ini

static Future<List<GuruRole>> getGuruRolesByYearAndGuru(String guruId, String tahunPelajaran) async {
  try {
    print('📋 [GuruRoles] Getting roles for guru: $guruId, year: $tahunPelajaran');
    
    final data = await _client
        .from('guru_roles')
        .select()
        .eq('guru_id', guruId)
        .eq('tahun_pelajaran', tahunPelajaran);
    
    if (data == null) {
      print('ℹ️ [GuruRoles] No data returned');
      return [];
    }
    
    if (data is! List) {
      print('⚠️ [GuruRoles] Data is not a List');
      return [];
    }
    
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
  /// Ambil semua wali kelas untuk suatu tahun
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

  /// Ambil semua BK assignments untuk suatu tahun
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

  /// Get all guru roles for a tahun pelajaran
  static Future<List<GuruRole>> getAllGuruRolesByYear(String tahunPelajaran) async {
    try {
      print('📋 [GuruRoles] Getting all roles for year: $tahunPelajaran');
      
      final data = await _client
          .from('guru_roles')
          .select()
          .eq('tahun_pelajaran', tahunPelajaran);
      
      if (data == null || data.isEmpty) {
        return [];
      }
      
      return (data as List)
          .map((m) => GuruRole.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
    } catch (e) {
      print('❌ [GuruRoles] Error getting all roles: $e');
      return [];
    }
  }

  // ==================== KELAS MANAGEMENT ====================

  /// Get semua kelas
  static Future<List<Map<String, dynamic>>> getKelas() async {
    try {
      print('📚 [Kelas] Getting all kelas');
      
      final data = await _client
          .from('kelas_wali')
          .select('*, users(nama)')
          .order('nama_kelas');
      
      return (data as List).map((e) => e as Map<String, dynamic>).toList();
    } catch (e) {
      print('❌ [Kelas] Error getting kelas: $e');
      return [];
    }
  }

  // ==================== STUDENTS ====================

  /// Ambil semua siswa
  static Future<List<Student>> getStudents() async {
    try {
      print('📚 [SupabaseService] Fetching students...');
      final data = await _client
          .from('students')
          .select()
          .order('nama_lengkap') as List<dynamic>;
      
      print('📚 [SupabaseService] Fetched ${data.length} students');
      final students = data
          .map((m) => Student.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
      
      for (var s in students) {
        print('   - ${s.namaLengkap} (${s.nisn}) dari kelas ${s.kelas}');
      }
      
      return students;
    } catch (e) {
      print('❌ Error getting students: $e');
      return [];
    }
  }

  /// Ambil siswa berdasarkan tahun pelajaran (server-side filter)
  static Future<List<Student>> getStudentsByYear(String tahunPelajaran) async {
    try {
      print('📚 [SupabaseService] Fetching students for year $tahunPelajaran...');
      final data = await _client
          .from('students')
          .select()
          .eq('tahun_pelajaran', tahunPelajaran)
          .order('nama_lengkap') as List<dynamic>;

      print('📚 [SupabaseService] Fetched ${data.length} students for $tahunPelajaran');
      final students = data
          .map((m) => Student.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
      return students;
    } catch (e) {
      print('❌ Error getting students by year: $e');
      return [];
    }
  }

  /// Ambil siswa berdasarkan NISN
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

  /// Ambil siswa berdasarkan ID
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

  /// Get semua siswa (untuk pencarian)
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

  /// Tambah siswa baru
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
      // Prepare data with only columns that exist in database
      Map<String, dynamic> insertData = {
        'nisn': nisn,
        'nama_lengkap': namaLengkap,
        'kelas': kelas,
      };

      // Add optional fields if provided
      if (tahunPelajaran != null) {
        insertData['tahun_pelajaran'] = tahunPelajaran;
      }
      if (jenisKelamin != null) {
        insertData['jenis_kelamin'] = jenisKelamin;
      }
      if (nomorAbsen != null) {
        insertData['nomor_absen'] = nomorAbsen;
      }
      if (tanggalLahir != null) {
        insertData['tanggal_lahir'] = tanggalLahir.toIso8601String();
      }
      if (alamat != null) {
        insertData['alamat'] = alamat;
      }
      if (namaWali != null) {
        insertData['nama_wali'] = namaWali;
      }
      if (noTeleponWali != null) {
        insertData['no_telepon_wali'] = noTeleponWali;
      }
      if (tempatLahir != null) {
        insertData['tempat_lahir'] = tempatLahir;
      }
      if (noTelepon != null) {
        insertData['no_telepon'] = noTelepon;
      }
      if (tempatTinggal != null) {
        insertData['tempat_tinggal'] = tempatTinggal;
      }

      await _client.from('students').insert(insertData);
      print('✅ Student added: $nisn - $namaLengkap');
      return true;
    } catch (e) {
      print('❌ Error adding student: $e');
      if (e.toString().contains('PGRST204')) {
        print('   → Column not found in database. Check schema.');
      }
      return false;
    }
  }

  /// Update siswa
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
      // Prepare data with only columns that exist in database
      Map<String, dynamic> updateData = {
        'nama_lengkap': namaLengkap,
        'kelas': kelas,
      };

      // Add optional fields if provided
      if (tahunPelajaran != null) {
        updateData['tahun_pelajaran'] = tahunPelajaran;
      }
      if (jenisKelamin != null) {
        updateData['jenis_kelamin'] = jenisKelamin;
      }
      if (nomorAbsen != null) {
        updateData['nomor_absen'] = nomorAbsen;
      }
      if (tanggalLahir != null) {
        updateData['tanggal_lahir'] = tanggalLahir.toIso8601String();
      }
      if (alamat != null) {
        updateData['alamat'] = alamat;
      }
      if (namaWali != null) {
        updateData['nama_wali'] = namaWali;
      }
      if (noTeleponWali != null) {
        updateData['no_telepon_wali'] = noTeleponWali;
      }
      if (tempatLahir != null) {
        updateData['tempat_lahir'] = tempatLahir;
      }
      if (noTelepon != null) {
        updateData['no_telepon'] = noTelepon;
      }
      if (tempatTinggal != null) {
        updateData['tempat_tinggal'] = tempatTinggal;
      }

      await _client.from('students').update(updateData).eq('id', id);
      print('✅ Student updated: $namaLengkap');
      return true;
    } catch (e) {
      print('❌ Error updating student: $e');
      return false;
    }
  }

  /// Hapus siswa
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

  /// Ambil semua pelanggaran dengan join students
  static Future<List<Violation>> getViolations() async {
    try {
      print('🚨 [SupabaseService] Fetching violations...');
      final data = await _client
          .from('violations')
          .select()
          .order('tanggal_pelanggaran', ascending: false) as List<dynamic>;
      
      print('🚨 [SupabaseService] Fetched ${data.length} violations');
      final violations = data
          .map((m) => Violation.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
      
      for (var v in violations.take(3)) {
        print('   - ${v.id} (student: ${v.studentId}) - ${v.jenisPerlanggaran}');
      }
      
      return violations;
    } catch (e) {
      print('❌ Error getting violations: $e');
      return [];
    }
  }

  /// Ambil pelanggaran berdasarkan student ID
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

  /// Tambah pelanggaran baru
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

  /// Ambil semua tindakan
  static Future<List<ActionLog>> getActions() async {
    try {
      print('📋 [SupabaseService] Fetching actions...');
      final data = await _client
          .from('actions')
          .select()
          .order('tanggal_tindakan', ascending: false) as List<dynamic>;
      
      print('📋 [SupabaseService] Fetched ${data.length} actions');
      final actions = data
          .map((m) => ActionLog.fromMap(m as Map<String, dynamic>, m['id']))
          .toList();
      
      for (var a in actions.take(3)) {
        print('   - ID=${a.id}, ViolationID=${a.violationId}, Status=${a.status}');
      }
      
      return actions;
    } catch (e) {
      print('❌ Error getting actions: $e');
      return [];
    }
  }

  /// Ambil tindakan berdasarkan violation ID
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

  /// Tambah tindakan baru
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

  /// Update status tindakan
  static Future<bool> updateActionStatus(String id, String status) async {
    try {
      print('🔄 [SupabaseService] Updating action $id status to: $status');
      
      // Validate status values - sesuai dengan database Supabase schema
      const validStatuses = ['pending', 'approved', 'rejected'];
      if (!validStatuses.contains(status)) {
        print('❌ [SupabaseService] Invalid status: $status. Allowed: $validStatuses');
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

  /// Delete action/laporan tindakan
  static Future<bool> deleteAction(String id) async {
    try {
      await _client.from('actions').delete().eq('id', id);
      return true;
    } catch (e) {
      print('Error deleting action: $e');
      return false;
    }
  }

  /// Delete violation dan semua actions-nya (cascade delete)
  static Future<bool> deleteViolation(String violationId) async {
    try {
      print('🗑️ [SupabaseService] Deleting violation: $violationId');
      
      // Delete semua actions yang punya violation ini dulu
      try {
        await _client.from('actions').delete().eq('violation_id', violationId);
        print('✅ Actions deleted for violation: $violationId');
      } catch (e) {
        print('⚠️ Error deleting actions: $e');
      }
      
      // Kemudian delete violation
      await _client.from('violations').delete().eq('id', violationId);
      print('✅ Violation deleted successfully');
      return true;
    } catch (e) {
      print('❌ Error deleting violation: $e');
      return false;
    }
  }

  // ==================== KELAS & WALI MANAGEMENT ====================

  /// Ambil semua kelas dengan informasi guru wali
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

  /// Ambil semua guru dengan role 'guru' dan bisa menjadi wali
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

  /// Insert kelas dengan guru wali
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

  /// Update kelas dengan guru wali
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

  /// Delete kelas from kelas table (cascade deletes related data)
  static Future<bool> deleteKelas(String kelasId) async {
    try {
      print('🗑️ [SupabaseService] Deleting kelas: $kelasId');
      await _client.from('kelas').delete().eq('id', kelasId);
      print('✅ Kelas deleted successfully');
      return true;
    } catch (e) {
      print('❌ Error deleting kelas: $e');
      return false;
    }
  }

  /// Delete kelas wali assignment
  static Future<bool> deleteKelasWali(String id) async {
    try {
      await _client.from('kelas_wali').delete().eq('id', id);
      return true;
    } catch (e) {
      print('Error deleting kelas wali: $e');
      return false;
    }
  }

  /// Ambil guru wali untuk kelas tertentu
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

  /// Ambil daftar semua kelas (untuk dropdown)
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

  /// Total skor pelanggaran siswa
  static Future<int> getTotalScoreByStudentId(String studentId) async {
    try {
      final violations = await getViolationsByStudentId(studentId);
      return violations.fold<int>(0, (sum, v) => sum + v.skorPerlanggaran);
    } catch (e) {
      return 0;
    }
  }

  // ==================== GURU WITH ROLES ====================

  /// Get all guru with their roles for current year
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

  // ==================== HELPER: Check User Exists ====================
  
  /// Check if user exists in users table (prevents FK constraint errors)
  static Future<bool> _userExists(String userId) async {
    try {
      final response = await _client
          .from('users')
          .select('id')
          .eq('id', userId)
          .limit(1);
      return response.isNotEmpty;
    } catch (e) {
      print('[WARNING] [SupabaseService] Failed to check user existence: $e');
      return false; // If we can't check, don't log
    }
  }

  // ==================== LOGIN SESSIONS ====================

  /// Log login session
  static Future<bool> logLoginSession(
    String guruId,
    String tahunAjar,
    String? sessionToken,
  ) async {
    try {
      // [FIX] Check if user exists before logging to prevent FK constraint errors
      final exists = await _userExists(guruId);
      if (!exists) {
        print('[WARNING] [LoginSession] User $guruId does not exist in users table, skipping log');
        return true; // Return true to not block the login process
      }
      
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
      // Silently skip FK constraint errors - these tables may not be properly set up
      if (e.code == '23503') {
        print('[WARNING] [LoginSession] FK constraint error for user $guruId');
        return true; // Don't fail - these are optional logging tables
      }
      print('Error logging login session: $e');
      return false;
    } catch (e) {
      print('Error logging login session: $e');
      return false;
    }
  }

  /// Log logout session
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

  /// Log audit trail untuk aktivitas penting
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
      // [FIX] Check if user exists before logging to prevent FK constraint errors
      final exists = await _userExists(userId);
      if (!exists) {
        print('[WARNING] [AuditLog] User $userId does not exist in users table, skipping log');
        return true; // Return true to not block the operation
      }
      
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
      // Silently skip FK constraint errors - these tables may not be properly set up
      if (e.code == '23503') {
        print('[WARNING] [AuditLog] FK constraint error for user $userId');
        return true; // Don't fail - these are optional logging tables
      }
      print('Error logging audit trail: $e');
      return false;
    } catch (e) {
      print('Error logging audit trail: $e');
      return false;
    }
  }

  /// Get audit log history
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

  /// Update current tahun ajar untuk guru
  static Future<bool> updateCurrentTahunAjar(String guruId, String tahunAjar) async {
    try {
      print('📝 [SupabaseService] Updating tahun ajar for user: $guruId to $tahunAjar');
      
      // Skip database update untuk operator hardcoded (tidak ada di users table)
      if (guruId == '123e4567-e89b-12d3-a456-426614174000') {
        print('✅ [SupabaseService] Skipping DB update for hardcoded operator');
        return true; // Hardcoded operator tidak perlu di-update ke DB
      }
      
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

  // ====== OPERATOR PROFILE METHODS ======

  /// Update operator email
  static Future<bool> updateUserEmail(String userId, String newEmail) async {
    try {
      print('🔄 [SupabaseService] Updating email for user: $userId');
      
      await _client.from('users').update({
        'email': newEmail.toLowerCase(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);

      print('✅ [SupabaseService] Email updated successfully');
      return true;
    } catch (e) {
      print('❌ [SupabaseService] updateUserEmail ERROR: $e');
      throw Exception('Gagal mengubah email: $e');
    }
  }

  /// Update operator password
  static Future<bool> updateUserPassword(
    String userId,
    String oldPasswordHash,
    String newPasswordHash,
  ) async {
    try {
      print('🔄 [SupabaseService] Updating password for user: $userId');

      // 🔥 Handle hardcoded operator - can't update in DB as it doesn't exist there
      if (userId == '123e4567-e89b-12d3-a456-426614174000') {
        print('⚠️ [SupabaseService] Updating hardcoded operator password');
        
        // Verify old password matches
        String hashedOld = oldPasswordHash;
        if (hashedOld != _operatorPasswordHash) {
          print('❌ [SupabaseService] Old password mismatch for operator');
          return false;
        }
        
        // Update the hardcoded password hash
        _operatorPasswordHash = newPasswordHash;
        print('✅ [SupabaseService] Operator password updated successfully');
        return true;
      }

      // 🔥 Try to find and verify old password hash
      try {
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

        // Update with new hash
        await _client.from('users').update({
          'password_hash': newPasswordHash,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', userId);

        print('✅ [SupabaseService] Password updated successfully');
        return true;
      } catch (e) {
        if (e.toString().contains('NoRows')) {
          print('❌ [SupabaseService] User not found: $userId');
          return false;
        }
        rethrow;
      }
    } catch (e) {
      print('❌ [SupabaseService] updateUserPassword ERROR: $e');
      throw Exception('Gagal mengubah password: $e');
    }
  }

  /// Sync kelas dari data siswa - automatis buat kelas jika belum ada
  static Future<List<String>> syncKelasFromStudents() async {
    try {
      print('🔄 [SupabaseService] Syncing kelas from students data');
      
      // Get all unique kelas from students
      final studentsData = await _client
          .from('students')
          .select('kelas')
              .not('is', 'kelas', null);
      
      final uniqueKelas = <String>{};
      for (final item in studentsData as List) {
        final kelas = item['kelas'] as String?;
        if (kelas != null && kelas.isNotEmpty) {
          uniqueKelas.add(kelas);
        }
      }
      
      print('📍 [SupabaseService] Found ${uniqueKelas.length} unique kelas from students');
      
      // Get existing kelas
      final existingKelas = await getAllKelas();
      final existingNames = existingKelas.map((k) => k.namaKelas).toSet();
      
      // Find new kelas to add
      final newKelas = uniqueKelas.difference(existingNames);
      print('✨ [SupabaseService] New kelas to create: $newKelas');
      
      final createdKelasIds = <String>[];
      
      // Create new kelas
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

  /// Ambil semua tahun ajaran dari master tabel (urut descending)
  static Future<List<String>> getTahunAjaran() async {
    try {
      final response = await _client
          .from('tahun_ajaran')
          .select('tahun')
          .order('tahun', ascending: false);
      return (response as List).map((e) => e['tahun'] as String).toList();
    } catch (e) {
      print('❌ [SupabaseService] Error getTahunAjaran: $e');
      // Fallback: return default list
      return ['2024/2025'];
    }
  }

  /// Tambah tahun ajaran baru ke master tabel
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

  /// Hapus tahun ajaran (jika tidak digunakan)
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

  /// Get guru roles history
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

  /// Modified assignGuruRole to include history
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
    
    // Insert role assignment
    await _client.from('guru_roles').insert({
      'id': roleId,
      'guru_id': guruId,
      'tahun_pelajaran': tahunPelajaran,
      'role': role,
      'kelas_assigned': kelasAssigned,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });

    // Catat history - skip changed_by if null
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

/// Modified updateGuruRole to include history
static Future<bool> updateGuruRole(
  String roleId, {
  String? kelasAssigned,
  String? changedBy, // tambahkan parameter ini
}) async {
  try {
    print('🔄 [GuruRoles] Updating role: $roleId');
    
    // Ambil data lama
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

    // Catat history - skip changed_by if null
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

/// Modified deleteGuruRole to include history and remove class assignments
static Future<bool> deleteGuruRole(String roleId, {String? changedBy}) async {
  try {
    print('🗑️  [GuruRoles] Deleting role: $roleId');
    
    // Ambil data lama
    final oldData = await _client
        .from('guru_roles')
        .select()
        .eq('id', roleId)
        .single();
    
    final guruId = oldData['guru_id'];
    final tahunPelajaran = oldData['tahun_pelajaran'];
    final role = oldData['role'];
    final kelasAssigned = oldData['kelas_assigned'];
    
    // ===== DELETE CLASS ASSIGNMENTS =====
    // Jika role adalah wali_kelas dan ada kelas yang di-assign, hapus dari kelas_wali
    if (role == 'wali_kelas' && kelasAssigned != null) {
      try {
        print('🔍 [GuruRoles] Looking for wali assignment for guru $guruId in kelas $kelasAssigned');
        
        // Cari kelas_tahun_id berdasarkan kelas name dan tahun
        final kelasTahunData = await _client
            .from('kelas_tahun')
            .select('id')
            .eq('tahun_pelajaran', tahunPelajaran)
            .inFilter('kelas_id', 
                  (await _client.from('kelas').select('id').eq('nama_kelas', kelasAssigned))
                    .map((k) => k['id']).toList());
        
        if (kelasTahunData.isNotEmpty) {
          final kelasTahunId = kelasTahunData[0]['id'];
          
          // Hapus dari kelas_wali
          final waliData = await _client
              .from('kelas_wali')
              .select('id')
              .eq('kelas_tahun_id', kelasTahunId)
              .eq('guru_id', guruId);
          
          if (waliData.isNotEmpty) {
            for (final wali in waliData) {
              await _client.from('kelas_wali').delete().eq('id', wali['id']);
              print('✅ [GuruRoles] Wali assignment removed: ${wali['id']}');
            }
          }
        }
      } catch (e) {
        print('⚠️ [GuruRoles] Warning: Could not remove wali assignment: $e');
        // Continue dengan delete role tetap jalan
      }
    }
    
    // Jika role adalah bk dan ada kelas yang di-assign, hapus dari kelas_bk
    if (role == 'bk' && kelasAssigned != null) {
      try {
        print('🔍 [GuruRoles] Looking for BK assignment for guru $guruId in kelas $kelasAssigned');
        
        // Cari kelas_tahun_id berdasarkan kelas name dan tahun
        final kelasTahunData = await _client
            .from('kelas_tahun')
            .select('id')
            .eq('tahun_pelajaran', tahunPelajaran)
            .inFilter('kelas_id', 
                (await _client.from('kelas').select('id').eq('nama_kelas', kelasAssigned))
                  .map((k) => k['id']).toList());
        
        if (kelasTahunData.isNotEmpty) {
          final kelasTahunId = kelasTahunData[0]['id'];
          
          // Hapus dari kelas_bk
          final bkData = await _client
              .from('kelas_bk')
              .select('id')
              .eq('kelas_tahun_id', kelasTahunId)
              .eq('guru_id', guruId);
          
          if (bkData.isNotEmpty) {
            for (final bk in bkData) {
              await _client.from('kelas_bk').delete().eq('id', bk['id']);
              print('✅ [GuruRoles] BK assignment removed: ${bk['id']}');
            }
          }
        }
      } catch (e) {
        print('⚠️ [GuruRoles] Warning: Could not remove BK assignment: $e');
        // Continue dengan delete role tetap jalan
      }
    }
    
    // Delete the role itself
    await _client.from('guru_roles').delete().eq('id', roleId);

    // Catat history - skip changed_by if null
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

  /// Update tahun pelajaran untuk siswa tertentu
  static Future<bool> updateStudentTahunPelajaran(String studentId, String tahunPelajaran) async {
    try {
      await _client
          .from('students')
          .update({'tahun_pelajaran': tahunPelajaran})
          .eq('id', studentId);
      return true;
    } catch (e) {
      print('Error updating student tahun pelajaran: $e');
      return false;
    }
  }

  /// Update tahun pelajaran untuk banyak siswa (massal)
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

  /// Update kelas untuk banyak siswa (massal)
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

  /// Create a new guru role (used by admin/operator to add roles for a specific year)
  static Future<bool> createGuruRole(String guruId, String tahunPelajaran, String role, String? kelasAssigned) async {
  try {
    // Check if role already exists
    final existingRoles = await _client
        .from('guru_roles')
        .select()
        .eq('guru_id', guruId)
        .eq('tahun_pelajaran', tahunPelajaran)
        .eq('role', role);
    
    if (existingRoles.isNotEmpty) {
      print('ℹ️ [SupabaseService] Role already exists for guru $guruId in $tahunPelajaran as $role');
      return false; // Role already exists, don't create duplicate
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

    // history - skip changed_by if null (foreign key constraint)
    try {
      await _client.from('guru_roles_history').insert({
        'id': const Uuid().v4(),
        'guru_id': guruId,
        'tahun_pelajaran': tahunPelajaran,
        'role': role,
        'kelas_new': kelasAssigned,
        'action': 'assign',
        // Note: changed_by skipped when null to avoid foreign key constraint error
        'changed_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('⚠️ [SupabaseService] Warning: Could not log history: $e');
      // Continue anyway - main role creation succeeded
    }

    return true;
  } catch (e) {
    print('❌ [SupabaseService] Error creating guru role: $e');
    return false;
  }
  }

  // ==================== PRESTASI MANAGEMENT ====================

  /// Get semua prestasi untuk siswa tertentu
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

  /// Get prestasi untuk tahun tertentu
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

  /// Tambah prestasi baru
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

  /// Update prestasi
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

  /// Hapus prestasi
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

  /// Get all orangtua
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

 // Add this constant near the top of the class
static const String _hardcodedOperatorId = '123e4567-e89b-12d3-a456-426614174000';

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

    // Use null for hardcoded operator to avoid FK constraint
    final createdByToInsert = createdBy == _hardcodedOperatorId ? null : createdBy;

    await _client.from('orangtua').insert({
      'id': id,
      'nama': nama,
      'email': email,
      'phone': phone,
      'address': address,
      'pekerjaan': pekerjaan,
      'hubungan_dengan_siswa': hubunganDenganSiswa ?? 'Orang Tua',
      'created_by': createdByToInsert,
      'created_at': DateTime.now().toIso8601String(),
    });

    print('✅ [Orangtua] Orangtua added successfully');
    return true;
  } catch (e) {
    print('❌ [Orangtua] Error adding orangtua: $e');
    return false;
  }
}

  /// Update orangtua info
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

  /// Delete orangtua
  static Future<bool> deleteOrangtua(String orangtuaId) async {
    try {
      print('🗑️  [Orangtua] Deleting orangtua: $orangtuaId');
      
      // Hapus relasi siswa terlebih dahulu
      await _client.from('orangtua_siswa').delete().eq('orangtua_id', orangtuaId);
      
      // Hapus orangtua
      await _client.from('orangtua').delete().eq('id', orangtuaId);
      
      print('✅ [Orangtua] Orangtua deleted successfully');
      return true;
    } catch (e) {
      print('❌ [Orangtua] Error deleting orangtua: $e');
      return false;
    }
  }

  /// Tambah relasi orangtua dengan siswa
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

/// Mencari siswa berdasarkan NISN atau nama (case-insensitive, partial match)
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
  /// Get siswa related to orangtua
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

  /// Remove relasi orangtua dengan siswa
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
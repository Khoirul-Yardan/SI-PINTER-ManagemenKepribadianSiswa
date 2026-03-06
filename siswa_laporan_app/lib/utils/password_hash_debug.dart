import 'package:crypto/crypto.dart';
import 'dart:convert';

/// Utility untuk debug password hashing
/// COPY OUTPUT DI BAWAH DAN PASTE KE SUPABASE ATAU VERIFIKASI ONLINE
class PasswordHashDebug {
  /// Generate hash untuk password tertentu
  static String generateHash(String password) {
    final hash = sha256.convert(utf8.encode(password)).toString();
    return hash;
  }

  /// Verify hash terhadap password
  static bool verifyHash(String password, String storedHash) {
    final computedHash = generateHash(password);
    return computedHash == storedHash;
  }

  /// Print semua password yang digunakan sistem
  static void printAllHashesUsed() {
    print('═' * 80);
    print('🔐 PASSWORD HASHES YANG DIGUNAKAN DI SISTEM');
    print('═' * 80);
    print('');

    // Operator password
    print('OPERATOR:');
    print('  Password: Operator@123');
    String operatorHash = generateHash('Operator@123');
    print('  SHA256 Hash: $operatorHash');
    print('  Constant di code: 448296e3138d4843057574ba9fbd21829f1f6d40891ce89664608ce55005a7ef');
    print('  Match: ${operatorHash == "448296e3138d4843057574ba9fbd21829f1f6d40891ce89664608ce55005a7ef"}');
    print('');

    // Guru default password
    print('GURU DEFAULT:');
    print('  Password: 123456');
    String guruHash = generateHash('123456');
    print('  SHA256 Hash: $guruHash');
    print('  Constant di code: e0ac69f7fdfde4dc0e85991cfab2d69855909db0e42e79479a579e21db400e40');
    print('  Match: ${guruHash == "e0ac69f7fdfde4dc0e85991cfab2d69855909db0e42e79479a579e21db400e40"}');
    print('');

    print('═' * 80);
    print('');

    // If mismatch, provide the correct hash
    if (guruHash != 'e0ac69f7fdfde4dc0e85991cfab2d69855909db0e42e79479a579e21db400e40') {
      print('⚠️  HASH MISMATCH TERDETEKSI!');
      print('');
      print('Update supabase_service.dart dengan hash yang benar:');
      print('  static const String _defaultGuruPasswordHash = \'$guruHash\';');
      print('');
    }

    if (operatorHash != '448296e3138d4843057574ba9fbd21829f1f6d40891ce89664608ce55005a7ef') {
      print('⚠️  OPERATOR HASH MISMATCH TERDETEKSI!');
      print('');
      print('Update supabase_service.dart dengan hash yang benar:');
      print('  static const String _operatorPasswordHash = \'$operatorHash\';');
      print('');
    }

    if (guruHash == 'e0ac69f7fdfde4dc0e85991cfab2d69855909db0e42e79479a579e21db400e40' &&
        operatorHash == '448296e3138d4843057574ba9fbd21829f1f6d40891ce89664608ce55005a7ef') {
      print('✅ SEMUA HASH BENAR! Tidak ada yang perlu di-update.');
    }
  }

  /// Test hash untuk verificatio
  static void testHashVerification() {
    print('');
    print('═' * 80);
    print('🧪 TEST HASH VERIFICATION');
    print('═' * 80);

    // Test guru password
    bool guruTest = verifyHash('123456', 'e0ac69f7fdfde4dc0e85991cfab2d69855909db0e42e79479a579e21db400e40');
    print('Test: "123456" == "e0ac69f7fdfde4dc0e85991cfab2d69855909db0e42e79479a579e21db400e40"');
    print('Result: $guruTest');
    print('');

    // Test operator password
    bool operatorTest =
        verifyHash('Operator@123', '448296e3138d4843057574ba9fbd21829f1f6d40891ce89664608ce55005a7ef');
    print('Test: "Operator@123" == "448296e3138d4843057574ba9fbd21829f1f6d40891ce89664608ce55005a7ef"');
    print('Result: $operatorTest');
    print('');

    print('═' * 80);
  }
}

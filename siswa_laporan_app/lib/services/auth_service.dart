import '../models/user_model.dart';
import 'supabase_service.dart';

class AuthService {
  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;

  /// Login dengan email dan password dari database
  /// Support: operator, admin, guru (single unified login)
  Future<bool> login(String email, String password) async {
    try {
      print('🔐 AuthService.login() - Attempting login for: $email');
      
      // Call SupabaseService.signIn
      final user = await SupabaseService.signIn(email, password);
      
      if (user != null) {
        print('✅ AuthService.login() - Login SUCCESS for: $email');
        print('✅ AuthService.login() - User role: ${user.role}');
        
        // Update current user
        _currentUser = user;
        return true;
      } else {
        print('❌ AuthService.login() - User returned NULL');
        return false;
      }
    } catch (e) {
      print('❌ AuthService.login() - Login FAILED: $e');
      return false;
    }
  }

  /// Logout dari Supabase
  Future<void> logout() async {
    try {
      await SupabaseService.signOut();
      _currentUser = null;
    } catch (e) {
      print('Logout error: $e');
    }
  }

  bool isLoggedIn() {
    return _currentUser != null;
  }
}

import '../models/student_model.dart';
import '../services/supabase_service.dart';

/// Search students by NISN or nama_lengkap with fuzzy matching
Future<List<Student>> searchStudents(String query) async {
  if (query.isEmpty) return [];
  
  try {
    // Ambil semua students dan filter di client-side (lebih fleksibel)
    final allStudents = await SupabaseService.getStudents();
    final lowerQuery = query.toLowerCase();
    
    return allStudents.where((student) {
      return student.nisn.toLowerCase().contains(lowerQuery) ||
             student.namaLengkap.toLowerCase().contains(lowerQuery) ||
             student.kelas.toLowerCase().contains(lowerQuery);
    }).toList();
  } catch (e) {
    print('Error searching students: $e');
    return [];
  }
}

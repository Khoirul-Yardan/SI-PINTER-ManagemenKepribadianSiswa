// lib/main.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'providers/auth_provider.dart';
import 'providers/violation_provider.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/operator_screen.dart';
import 'screens/input_violation_screen.dart';
import 'screens/detail_violation_screen.dart';
import 'screens/report_screen.dart';
import 'screens/scan_barcode_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'utils/password_hash_debug.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  
  print('\n\n=== PASSWORD HASH DEBUG ===');
  PasswordHashDebug.printAllHashesUsed();
  PasswordHashDebug.testHashVerification();
  print('==========================\n\n');
  
  // ===== HIDE SYSTEM NAVIGATION BAR FOR FULLSCREEN MODE =====
  // Gunakan immersiveSticky agar navigation bar auto-hide
  // tapi user bisa swipe untuk momentarily show
  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
  );
  
  // Set status bar dan navigation bar dengan warna transparan
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  
  // Portrait orientation only
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  await Supabase.initialize(
    url: 'https://cvekgslyryzhroygntmo.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImN2ZWtnc2x5cnl6aHJveWdudG1vIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzIyNDY5ODQsImV4cCI6MjA4NzgyMjk4NH0.yyQZ2ZglAgRxdTcnsi25LVZhGTpqQl40LgWd7sUrexg',
  );
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ViolationProvider()),
      ],
      child: MaterialApp(
        title: 'Laporan Kepribadian Siswa',
        locale: const Locale('id', 'ID'),
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.blue,
            brightness: Brightness.light,
          ),
          appBarTheme: const AppBarTheme(
            elevation: 0,
            centerTitle: true,
          ),
        ),
        // Langsung ke login
        initialRoute: '/login',
        routes: {
          '/login': (context) => const LoginScreen(),
          '/dashboard': (context) => const DashboardScreen(),
          '/operator': (context) => const OperatorScreen(),
          '/scan-barcode': (context) => const ScanBarcodeScreen(),
          '/input-violation': (context) => const InputViolationScreen(),
          '/report': (context) => const ReportScreen(),
          '/detail-violation': (context) {
            final studentId = ModalRoute.of(context)?.settings.arguments as String?;
            if (studentId == null) {
              return const Scaffold(
                body: Center(child: Text('ID siswa tidak ditemukan')),
              );
            }
            return DetailViolationScreen(studentId: studentId);
          },
        },
      ),
    );
  }
}
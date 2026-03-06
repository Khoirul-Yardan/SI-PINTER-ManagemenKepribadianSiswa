// lib/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../providers/violation_provider.dart';
import '../models/violation_model.dart';
import 'report_screen.dart';
import 'action_screen.dart';
import 'prestasi_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  late TabController _tabController;
  String? _selectedRole;
  bool _showAllViolationsInCatatan = false; // Toggle untuk view semua vs anak wali saja

  // [FIX] Calculate tab count based on role
  int _getTabCount(String? role) {
    // Always 2 tabs (Dashboard, Catatan) + Prestasi (3 for mapel)
    // + 2 more if role is not 'mapel' (Tindakan, Laporan) = 5 total
    if (role == 'mapel') return 3; // Dashboard, Catatan, Prestasi
    return 5; // Dashboard, Catatan, Tindakan, Laporan, Prestasi
  }

  @override
  void initState() {
    super.initState();
    
    // [FIX] TabController length depends on role - start with 4, will be updated if needed
    // Get initial role from authProvider if available
    final authProvider = context.read<AuthProvider>();
    final tabCount = _getTabCount(authProvider.selectedRole);
    _tabController = TabController(length: tabCount, vsync: this, initialIndex: 0);
    // [FIX] Add listener to track tab changes for FloatingActionButton
    _tabController.addListener(() {
      setState(() {
        _selectedIndex = _tabController.index;
      });
    });
    _checkAndShowRoleSelection();
    
    // 🔥 Load data dengan tahun_pelajaran yang sesuai
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = context.read<AuthProvider>();
      final violationProvider = context.read<ViolationProvider>();
      violationProvider.loadData(tahunPelajaran: authProvider.currentTahunAjar);
    });
  }

  void _checkAndShowRoleSelection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = context.read<AuthProvider>();
      final violationProvider = context.read<ViolationProvider>();
      
      // 🔥 Check for target tab from provider (set by addAction or other screens)
      final providerTargetTab = violationProvider.targetTabIndex;
      if (providerTargetTab > 0) {
        print('🎯 [Dashboard] Animating to target tab from provider: $providerTargetTab');
        _tabController.animateTo(providerTargetTab);
        violationProvider.getAndResetTargetTab(); // Reset it after using
      }
      
      final roles = authProvider.availableRolesForCurrentYear;

      if (roles.length > 1 && authProvider.selectedRole == null) {
        _showRoleSelectionDialog();
      } else if (roles.isNotEmpty && authProvider.selectedRole == null) {
        authProvider.setSelectedRole(roles.first);
        _updateRoleAndTabs(roles.first);
      } else {
        _updateRoleAndTabs(authProvider.selectedRole);
      }
    });
  }

  // [FIX] Helper to update role and recreate TabController if needed
  void _updateRoleAndTabs(String? newRole) {
    final oldTabCount = _tabController.length;
    final newTabCount = _getTabCount(newRole);
    
    setState(() {
      _selectedRole = newRole;
    });
    
    // [FIX] If tab count changes, recreate TabController
    if (oldTabCount != newTabCount) {
      _tabController.dispose();
      _tabController = TabController(length: newTabCount, vsync: this, initialIndex: 0);
      // [FIX] Add listener to update _selectedIndex when tab changes
      _tabController.addListener(() {
        setState(() {
          _selectedIndex = _tabController.index;
        });
      });
      print('[WARNING] TabController recreated: $oldTabCount → $newTabCount tabs for role $newRole');
    }
  }

  void _showRoleSelectionDialog() {
    final authProvider = context.read<AuthProvider>();
    final roles = authProvider.availableRolesForCurrentYear;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Pilih Peran Anda'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: roles.map((role) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () {
                  authProvider.setSelectedRole(role);
                  _updateRoleAndTabs(role);
                  Navigator.pop(context);
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _getRoleGradient(role),
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(_getRoleIcon(role), color: Colors.white),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _getRoleName(role),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              _getRoleDescription(role),
                              style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  IconData _getRoleIcon(String role) {
    switch (role) {
      case 'wali_kelas': return Icons.people_alt;
      case 'bk': return Icons.psychology;
      case 'mapel': return Icons.school;
      case 'ketertiban': return Icons.gavel;
      default: return Icons.person;
    }
  }

  String _getRoleName(String role) {
    switch (role) {
      case 'wali_kelas': return 'Wali Kelas';
      case 'bk': return 'Guru BK';
      case 'mapel': return 'Guru Mata Pelajaran';
      case 'ketertiban': return 'Guru Ketertiban';
      default: return role;
    }
  }

  String _getRoleDescription(String role) {
    switch (role) {
      case 'wali_kelas': return 'Kelola siswa di kelas Anda';
      case 'bk': return 'Tangani pelanggaran siswa';
      case 'mapel': return 'Laporkan pelanggaran siswa';
      case 'ketertiban': return 'Tindak pelanggaran siswa';
      default: return 'Akses sesuai role';
    }
  }

  List<Color> _getRoleGradient(String role) {
    switch (role) {
      case 'wali_kelas': return [Colors.blue.shade700, Colors.blue.shade500];
      case 'bk': return [Colors.purple.shade700, Colors.purple.shade500];
      case 'mapel': return [Colors.green.shade700, Colors.green.shade500];
      case 'ketertiban': return [Colors.orange.shade700, Colors.orange.shade500];
      default: return [Colors.grey.shade700, Colors.grey.shade500];
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final violationProvider = context.watch<ViolationProvider>();

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.blue.shade50, Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 120,
              floating: true,
              pinned: true,
              backgroundColor: Colors.blue.shade700,
              flexibleSpace: FlexibleSpaceBar(
                titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
                title: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _selectedRole != null ? _getRoleIcon(_selectedRole!) : Icons.dashboard,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            authProvider.currentUser?.nama ?? 'Guru',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _selectedRole != null ? _getRoleName(_selectedRole!) : 'Guru',
                            style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.9)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today, color: Colors.white, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        authProvider.currentTahunAjar,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (authProvider.availableRolesForCurrentYear.length > 1)
                  IconButton(
                    icon: const Icon(Icons.switch_account),
                    onPressed: _showRoleSelectionDialog,
                    tooltip: 'Ganti Peran',
                  ),
                PopupMenuButton(
                  icon: const Icon(Icons.more_vert),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      child: const Text('Logout'),
                      onTap: () {
                        context.read<AuthProvider>().logout();
                        Navigator.of(context).pushReplacementNamed('/login');
                      },
                    ),
                  ],
                ),
              ],
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _SliverAppBarDelegate(
                TabBar(
                  controller: _tabController,
                  labelColor: Colors.blue.shade700,
                  unselectedLabelColor: Colors.grey,
                  indicatorColor: Colors.blue.shade700,
                  indicatorWeight: 3,
                  isScrollable: false,
                  tabAlignment: TabAlignment.fill,
                  tabs: [ 
                    Tab(
                      icon: const Icon(Icons.dashboard, size: 20),
                      text: 'Dashboard',
                      iconMargin: const EdgeInsets.only(bottom: 4),
                    ),
                    Tab(
                      icon: const Icon(Icons.edit_note, size: 20),
                      text: 'Catatan',
                      iconMargin: const EdgeInsets.only(bottom: 4),
                    ),
                    // [FIX] Conditionally show tabs to match TabBarView children
                    if (authProvider.selectedRole != 'mapel')
                      Tab(
                        icon: const Icon(Icons.assignment, size: 20),
                        text: 'Tindakan',
                        iconMargin: const EdgeInsets.only(bottom: 4),
                      ),
                    if (authProvider.selectedRole != 'mapel')
                      Tab(
                        icon: const Icon(Icons.report, size: 20),
                        text: 'Laporan',
                        iconMargin: const EdgeInsets.only(bottom: 4),
                      ),
                    Tab(
                      icon: const Icon(Icons.emoji_events, size: 20),
                      text: 'Prestasi',
                      iconMargin: const EdgeInsets.only(bottom: 4),
                    ),
                  ],
                ),
              ),
            ),
            SliverFillRemaining(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildDashboardTab(context, authProvider, violationProvider),
                  _buildViolationTab(context, authProvider, violationProvider),
                  if (authProvider.selectedRole != 'mapel') _buildActionTab(context, authProvider, violationProvider),
                  if (authProvider.selectedRole != 'mapel') const ReportScreen(),
                  const PrestasiScreen(),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: _selectedIndex == 1
          ? FloatingActionButton.extended(
              onPressed: () {
                // Navigate to input violation screen untuk manual input
                Navigator.of(context).pushNamed('/input-violation').then((_) {
                  // Reload data setelah input
                  final authProvider = context.read<AuthProvider>();
                  final violationProvider = context.read<ViolationProvider>();
                  violationProvider.loadData(tahunPelajaran: authProvider.currentTahunAjar);
                });
              },
              backgroundColor: Colors.orange.shade600,
              icon: const Icon(Icons.add),
              label: const Text('Input Manual'),
            )
          : ((_selectedIndex == 2 && authProvider.selectedRole == 'mapel') || 
              (_selectedIndex == 4 && authProvider.selectedRole != 'mapel'))
              ? (authProvider.selectedRole == 'wali_kelas'
                  ? FloatingActionButton.extended(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (dialogContext) => AddPrestasiDialog(
                            onPrestasiAdded: () {
                              setState(() {});
                            },
                          ),
                        );
                      },
                      backgroundColor: Colors.amber.shade600,
                      icon: const Icon(Icons.emoji_events),
                      label: const Text('Prestasi'),
                    )
                  : null)
              : null,
    );
  }

  Map<String, Map<String, dynamic>> _getFilteredAggregated(
      ViolationProvider violationProvider, AuthProvider authProvider) {
    final selectedRole = authProvider.selectedRole;
    final aggregated = violationProvider.getAggregatedViolationsByStudent();

    print('🔐 [DashboardScreen._getFilteredAggregated]');
    print('   - Selected role: $selectedRole');
    print('   - Total aggregated: ${aggregated.length}');

    // Jika guru mapel, tampilkan data dari laporan yang mereka buat
    if (selectedRole == 'mapel') {
      final currentUserId = authProvider.currentUser?.id ?? '';
      final filtered = Map.fromEntries(
        aggregated.entries.where((entry) {
          final violations = List<Violation>.from(entry.value['violations']);
          // Filter: hanya tampilkan siswa yang memiliki laporan dari guru mapel ini
          final hasViolationFromThisTeacher = violations.any((v) => v.guruInputId == currentUserId);
          if (!hasViolationFromThisTeacher) {
            print('   ❌ Filtered OUT: ${entry.value['nama']} - Tidak ada laporan dari guru ini');
          } else {
            print('   ✅ Filtered IN: ${entry.value['nama']} - Ada laporan dari guru ini');
          }
          return hasViolationFromThisTeacher;
        }),
      );
      print('   - Guru mapel filtered result: ${filtered.length} students');
      return filtered;
    }

    if (selectedRole == 'wali_kelas') {
      final waliKelasId = authProvider.waliKelasId;
      print('   - Wali Kelas ID: "$waliKelasId" (type: ${waliKelasId?.runtimeType})');
      
      if (waliKelasId == null) {
        print('   [WARNING] Wali kelas role selected but waliKelasId is null!');
        print('   📊 All student kelas values in aggregated:');
        for (var entry in aggregated.entries) {
          print('      - ${entry.value['nama']}: kelas="${entry.value['kelas']}" (type: ${entry.value['kelas'].runtimeType})');
        }
        return {};
      }
      
      final filtered = Map.fromEntries(
        aggregated.entries.where((entry) {
          final studentKelas = entry.value['kelas'] as String?;
          // 🔥 Normalize comparison - trim whitespace
          final studentKelasNorm = studentKelas?.trim() ?? '';
          final waliKelasIdNorm = waliKelasId.trim();
          
          final match = studentKelasNorm == waliKelasIdNorm;
          
          if (!match) {
            print('   ❌ Filtered OUT: ${entry.value['nama']} (kelas: "$studentKelas" != "$waliKelasId")');
          } else {
            print('   ✅ Filtered IN: ${entry.value['nama']} (kelas: "$studentKelas" == "$waliKelasId")');
          }
          return match;
        }),
      );
      print('   - Filtered result: ${filtered.length} students');
      return filtered;
    } else {
      print('   - No filter applied, returning all ${aggregated.length} students');
      // 📊 Print all kelas for debugging
      final kelasList = aggregated.entries.map((e) => e.value['kelas']).toSet().toList();
      print('   - All kelas in data: $kelasList');
      return aggregated;
    }
  }

  Widget _buildDashboardTab(BuildContext context, AuthProvider authProvider,
      ViolationProvider violationProvider) {
    final filteredAggregated = _getFilteredAggregated(violationProvider, authProvider);
    final newStudents = _getNewestViolationStudents(filteredAggregated, 3);
    final topScoreStudents = _getTopScoreStudents(filteredAggregated, 5);
    final isMapel = authProvider.selectedRole == 'mapel';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 🎨 Dashboard untuk guru mapel
        if (isMapel)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.green.shade50, Colors.blue.shade50],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.school, color: Colors.green.shade700, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Guru Mata Pelajaran',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey),
                          ),
                          Text(
                            authProvider.currentUser?.nama ?? 'Guru',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 1.5,
          children: [
            _buildStatCard('Total Siswa', filteredAggregated.length.toString(), Icons.people, Colors.blue),
            _buildStatCard(
              isMapel ? 'Laporan Saya' : 'Total Pelanggaran',
              violationProvider.violations.length.toString(),
              Icons.warning,
              Colors.orange,
            ),
            if (!isMapel) _buildStatCard('Total Tindakan', violationProvider.actions.length.toString(), Icons.assignment_turned_in, Colors.green),
            if (!isMapel) _buildStatCard('Total Laporan', violationProvider.reports.length.toString(), Icons.report, Colors.purple),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(10)),
                    child: Icon(Icons.flash_on, color: Colors.blue.shade700),
                  ),
                  const SizedBox(width: 12),
                  const Text('Aksi Cepat', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildQuickActionButton(
                      icon: Icons.qr_code_2,
                      label: 'Scan & Lapor',
                      color: Colors.red,
                      onTap: () => Navigator.of(context).pushNamed('/scan-barcode'),
                    ),
                  ),
                  if (!isMapel) ...[  
      const SizedBox(width: 12),
      Expanded(
        child: _buildQuickActionButton(
          icon: Icons.assignment,
          label: 'Tindakan',
          color: Colors.purple,
          onTap: () => _tabController.animateTo(2),
        ),
      ),
    ],
  ],
)
            ],
          ),
        ),
        const SizedBox(height: 24),
        if (newStudents.isNotEmpty) ...[
          _buildSectionHeader('Siswa Baru Pelanggaran', '${newStudents.length} siswa', Icons.new_releases, Colors.orange),
          const SizedBox(height: 12),
          ...newStudents.map((student) => _buildStudentCard(student)),
        ],
        if (topScoreStudents.isNotEmpty) ...[
          const SizedBox(height: 24),
          _buildSectionHeader('Skor Tertinggi', '${topScoreStudents.length} siswa', Icons.leaderboard, Colors.red),
          const SizedBox(height: 12),
          ...topScoreStudents.map((student) => _buildStudentCard(student, showRank: true)),
        ],
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [color.withOpacity(0.1), Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
            Text(title, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionButton({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, String subtitle, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStudentCard(Map<String, dynamic> studentData, {bool showRank = false}) {
    final totalScore = studentData['totalScore'] as int;
    final scoreColor = _getScoreColor(totalScore);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () {
          Navigator.of(context).pushNamed('/detail-violation', arguments: studentData['studentId']);
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: showRank ? [Colors.amber.shade700, Colors.orange.shade700] : [Colors.blue.shade700, Colors.blue.shade500],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: showRank
                      ? Text('#${studentData['rank'] ?? 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
                      : Text(studentData['nama'][0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(studentData['nama'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text('Kelas: ${studentData['kelas']} | NIS: ${studentData['nisn']}',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: scoreColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: scoreColor),
                ),
                child: Text(totalScore.toString(), style: TextStyle(color: scoreColor, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _getNewestViolationStudents(Map<String, Map<String, dynamic>> aggregated, int limit) {
    final students = aggregated.values.toList();
    students.sort((a, b) {
      final dateA = a['lastViolationDate'] as DateTime?;
      final dateB = b['lastViolationDate'] as DateTime?;
      if (dateA == null || dateB == null) return 0;
      return dateB.compareTo(dateA);
    });
    return students.take(limit).toList();
  }

  List<Map<String, dynamic>> _getTopScoreStudents(Map<String, Map<String, dynamic>> aggregated, int limit) {
    final students = aggregated.values.toList();
    students.sort((a, b) {
      final scoreA = a['totalScore'] as int;
      final scoreB = b['totalScore'] as int;
      return scoreB.compareTo(scoreA);
    });
    return students.asMap().entries.map((e) {
      e.value['rank'] = e.key + 1;
      return e.value;
    }).take(limit).toList();
  }

  Color _getScoreColor(int score) {
    if (score >= 100) return Colors.red;
    if (score >= 41) return Colors.orange;
    return Colors.green;
  }

  // ==================== TAB PELANGGARAN (diperbaiki) ====================
  Widget _buildViolationTab(BuildContext context, AuthProvider authProvider,
      ViolationProvider violationProvider) {
    // Determine which data to show
    final Map<String, Map<String, dynamic>> dataToShow;
    
    if (authProvider.selectedRole == 'wali_kelas' && !_showAllViolationsInCatatan) {
      // Wali Kelas: Hanya lihat anak-anak walinya
      dataToShow = _getFilteredAggregated(violationProvider, authProvider);
    } else {
      // Semua atau mapel: Lihat semua pelanggaran
      dataToShow = violationProvider.getAggregatedViolationsByStudent();
    }
    
    print('📊 [DashboardScreen._buildViolationTab]');
    print('   - Show All Violations: $_showAllViolationsInCatatan');
    print('   - Role: ${authProvider.selectedRole}');
    print('   - Data count: ${dataToShow.length}');
    
    final allViolations = <Map<String, dynamic>>[];

    for (var entry in dataToShow.values) {
      // 🔥 PERBAIKAN: gunakan List<Violation>.from
      final violations = List<Violation>.from(entry['violations']);
      for (var v in violations) {
        allViolations.add({
          'id': v.id,
          'studentId': entry['studentId'],
          'studentName': entry['nama'],
          'studentKelas': entry['kelas'],
          'studentNisn': entry['nisn'],
          'jenis': v.jenisPerlanggaran,
          'skor': v.skorPerlanggaran,
          'tanggal': v.tanggalPerlanggaran,
          'deskripsi': v.deskripsi ?? '',
          'guruPelapor': v.guruInputNama,
          'guruInputId': v.guruInputId,
          'actionStatus': violationProvider.getActionStatusByViolationId(v.id),
        });
      }
    }

    // 🔥 SORT & FILTER: Incomplete violations first (Belum ada tindakan, pending), hide approved, then by date
    allViolations.sort((a, b) {
      final statusA = a['actionStatus'];
      final statusB = b['actionStatus'];
      
      // Priority: Belum ada tindakan (0), pending (1), approved (2 - will be hidden)
      final priorityA = statusA == 'approved' ? 2 : (statusA == 'pending' ? 1 : 0);
      final priorityB = statusB == 'approved' ? 2 : (statusB == 'pending' ? 1 : 0);
      
      if (priorityA != priorityB) {
        return priorityA.compareTo(priorityB); // Lower priority = earlier in list
      }
      
      // If same priority, sort by date (newest first)
      return b['tanggal'].compareTo(a['tanggal']);
    });

    // Build tab content dengan toggle untuk wali_kelas
    Widget violationContent;
    
    if (allViolations.isEmpty) {
      // 🔍 Diagnostik ketika violations kosong
      final hasViolations = violationProvider.violations.isNotEmpty;
      final hasAggregated = dataToShow.isNotEmpty;
      
      violationContent = Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.info_outline, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text('Belum ada pelanggaran', style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
            const SizedBox(height: 24),
            if (!hasViolations)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32.0),
                child: Text(
                  'Debug: Violations data kosong dari provider',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.red.shade600, fontSize: 12),
                ),
              ),
            if (hasViolations && !hasAggregated)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32.0),
                child: Text(
                  'Debug: Violations ada (${violationProvider.violations.length}) tapi student data tidak match',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.orange.shade600, fontSize: 12),
                ),
              ),
          ],
        ),
      );
    } else {
      violationContent = ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: allViolations.length,
        itemBuilder: (context, index) {
          final v = allViolations[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.red.shade100,
                        child: Text(v['studentName'][0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(v['studentName'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            Text('${v['studentKelas']} | NIS: ${v['studentNisn']}', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                          ],
                        ),
                      ),
                      if (v['actionStatus'] != 'approved')
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red),
                          ),
                          child: Text('+${v['skor']}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                        ),
                      if (v['actionStatus'] == 'approved')
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.green),
                          ),
                          child: const Text('✓ Selesai', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(v['jenis'], style: const TextStyle(fontWeight: FontWeight.w600)),
                        if (v['deskripsi'].isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(v['deskripsi'], style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat('dd MMM yyyy', 'id_ID').format(v['tanggal']),
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                            ),
                            Text(
                              'Guru: ${v['guruPelapor']}',
                              style: TextStyle(fontSize: 11, color: Colors.blue.shade700, fontStyle: FontStyle.italic),
                            ),
                          ],
                        ),
                      ),
                      // [FIX] Delete button - only show if current user created this violation
                      if (authProvider.currentUser?.id == v['guruInputId'])
                        IconButton(
                          onPressed: () => _showDeleteViolationDialog(context, v['id']),
                          icon: const Icon(Icons.delete, color: Colors.red),
                          tooltip: 'Hapus laporan ini',
                          iconSize: 20,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: violationProvider.getActionStatusColor(violationProvider.getActionStatusByViolationId(v['id'])).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: violationProvider.getActionStatusColor(violationProvider.getActionStatusByViolationId(v['id']))),
                    ),
                    child: Text(
                      violationProvider.getActionStatusDisplay(violationProvider.getActionStatusByViolationId(v['id'])),
                      style: TextStyle(
                        color: violationProvider.getActionStatusColor(violationProvider.getActionStatusByViolationId(v['id'])),
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    // Return dengan toggle untuk wali_kelas
    if (authProvider.selectedRole == 'wali_kelas') {
      return Column(
        children: [
          // Toggle untuk view semua vs anak wali saja
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade200),
              ),
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _showAllViolationsInCatatan = false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                        decoration: BoxDecoration(
                          color: !_showAllViolationsInCatatan ? Colors.blue.shade700 : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.group,
                              color: !_showAllViolationsInCatatan ? Colors.white : Colors.blue.shade700,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Anak Wali',
                              style: TextStyle(
                                color: !_showAllViolationsInCatatan ? Colors.white : Colors.blue.shade700,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _showAllViolationsInCatatan = true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                        decoration: BoxDecoration(
                          color: _showAllViolationsInCatatan ? Colors.blue.shade700 : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.list,
                              color: _showAllViolationsInCatatan ? Colors.white : Colors.blue.shade700,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Semua',
                              style: TextStyle(
                                color: _showAllViolationsInCatatan ? Colors.white : Colors.blue.shade700,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: violationContent),
        ],
      );
    }

    return violationContent;
  }

  // ==================== TAB TINDAKAN (diperbaiki) ====================
  Widget _buildActionTab(BuildContext context, AuthProvider authProvider,
      ViolationProvider violationProvider) {
    final filteredAggregated = _getFilteredAggregated(violationProvider, authProvider);
    final allViolations = <Map<String, dynamic>>[];

    for (var entry in filteredAggregated.values) {
      // 🔥 PERBAIKAN: gunakan List<Violation>.from
      final violations = List<Violation>.from(entry['violations']);
      for (var v in violations) {
        final status = violationProvider.getActionStatusByViolationId(v.id);
        // 🔥 Only show violations that are PENDING or don't have actions yet
        // APPROVED violations will go to Laporan tab instead
        if (status == 'pending' || status == 'Belum ada tindakan') {
          allViolations.add({
            'id': v.id,
            'studentId': entry['studentId'],
            'studentName': entry['nama'],
            'studentKelas': entry['kelas'],
            'studentNisn': entry['nisn'],
            'jenis': v.jenisPerlanggaran,
            'skor': v.skorPerlanggaran,
            'tanggal': v.tanggalPerlanggaran,
            'deskripsi': v.deskripsi ?? '',
            'guruPelapor': v.guruInputNama,
            'status': status,
          });
        }
      }
    }

    allViolations.sort((a, b) => b['tanggal'].compareTo(a['tanggal']));

    if (allViolations.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.done_all, size: 64, color: Colors.green.shade300),
            const SizedBox(height: 16),
            Text('Semua pelanggaran sudah ditindaklanjuti', style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: allViolations.length,
      itemBuilder: (context, index) {
        final v = allViolations[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.purple.shade100,
                      child: Text(v['studentName'][0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.purple)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(v['studentName'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          Text('${v['studentKelas']} | NIS: ${v['studentNisn']}', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red),
                      ),
                      child: Text('+${v['skor']}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(v['jenis'], style: const TextStyle(fontWeight: FontWeight.w600)),
                      if (v['deskripsi'].isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(v['deskripsi'], style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('dd MMM yyyy', 'id_ID').format(v['tanggal']),
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.orange),
                      ),
                      child: Text(
                        v['status'],
                        style: const TextStyle(color: Colors.orange, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => ActionScreen(
                            violationId: v['id'],
                            violation: Violation(
                              id: v['id'],
                              studentId: v['studentId'],
                              jenisPerlanggaran: v['jenis'],
                              deskripsi: v['deskripsi'],
                              skorPerlanggaran: v['skor'],
                              tanggalPerlanggaran: v['tanggal'],
                              guruInputId: '',
                              guruInputNama: v['guruPelapor'],
                              createdAt: v['tanggal'],
                            ),
                            studentName: v['studentName'],
                          ),
                        ),
                      ).then((_) {
                        // 🔥 Reload data with correct tahun_pelajaran
                        final authProvider = context.read<AuthProvider>();
                        final violationProvider = context.read<ViolationProvider>();
                        violationProvider.loadData(tahunPelajaran: authProvider.currentTahunAjar);
                      });
                    },
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text('BERIKAN TINDAKAN'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple.shade600,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // [FIX] Delete violation dialog - only guru who created it can delete
  void _showDeleteViolationDialog(BuildContext context, String violationId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Laporan Pelanggaran?'),
        content: const Text('Apakah Anda yakin ingin menghapus laporan ini?\nTindakan ini tidak dapat dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteViolation(context, violationId);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  // Helper to delete violation
  Future<void> _deleteViolation(BuildContext context, String violationId) async {
    try {
      final violationProvider = context.read<ViolationProvider>();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Menghapus laporan...')),
      );
      
      // Delete the violation with current guru id and role
      final authProvider = context.read<AuthProvider>();
      final success = await violationProvider.deleteReportByOwner(
        violationId,
        authProvider.currentUser?.id ?? '',
        userRole: 'guru',
      );
      
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('[OK] Laporan berhasil dihapus'),
              backgroundColor: Colors.green,
            ),
          );
          // Reload data
          violationProvider.loadData(tahunPelajaran: authProvider.currentTahunAjar);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('[ERROR] Gagal menghapus laporan'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('[ERROR] Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      print('[ERROR] [DashboardScreen] Delete violation error: $e');
    }
  }
}

// ==================== SLIVER DELEGATE ====================
class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  _SliverAppBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) => 
      oldDelegate.tabBar != tabBar || oldDelegate.tabBar.controller != tabBar.controller;
}
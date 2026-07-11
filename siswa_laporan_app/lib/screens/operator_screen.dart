import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/student_model.dart';
import '../models/guru_role_model.dart';
import '../models/kelas_model.dart';
import '../services/supabase_service.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/violation_provider.dart';
import 'package:intl/intl.dart';
import 'violation_management_screen.dart';
import 'add_student_screen.dart';
import 'kelas_management_screen.dart';
import 'operator_profile_screen.dart';

// ===== CONSTANT DECORATIONS untuk optimize =====
const _contentGradient = BoxDecoration(
  gradient: LinearGradient(
    colors: [Color(0xFFF0F8FF), Colors.white],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  ),
);

class OperatorScreen extends StatefulWidget {
  const OperatorScreen({super.key});

  @override
  State<OperatorScreen> createState() => _OperatorScreenState();
}

class _OperatorScreenState extends State<OperatorScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<AppUser> _guruList = [];
  List<Student> _siswList = [];
  List<dynamic> _orangtuaList = []; // New: for parent management
  List<Kelas> _allKelasFromDB = []; // Master kelas dari database
  Map<String, List<GuruRole>> _guruRoles = {};
  Map<String, List<Map<String, dynamic>>> _guruWaliAssignments = {};
  Map<String, List<Map<String, dynamic>>> _guruBKAssignments = {};
  bool _isLoading = false;
  String _searchQuery = '';
  List<String> _availableTahunAjar = [];
  String _selectedTahunAjar = '';

  // State untuk bulk update siswa
  bool _selectAll = false;
  Set<String> _selectedStudentIds = {};
  String _lastLoadedYear = ''; // Track tahun yang terakhir di-load
  String? _selectedClassFilter; // Filter siswa by class
  String _guruOrangtuaFilter = 'all'; // Filter untuk guru/orangtua view: 'all', 'guru', 'orangtua'

  // ===== CACHE VARIABLES untuk optimize performance =====
  late List<AppUser> _cachedFilteredGuru;
  late List<Student> _cachedFilteredSiswa;
  late List<Student> _cachedFilteredSiswaByTahun;
  late List<dynamic> _cachedFilteredOrangtua;
  late List<String> _cachedAvailableClasses;
  String _lastSearchQueryCache = '';
  String? _lastClassFilterCache;
  bool _guruCacheValid = false;
  bool _siswaCacheValid = false;
  bool _siswaTahunCacheValid = false;
  bool _orangtuaCacheValid = false;
  bool _classesCacheValid = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);

    _tabController.addListener(() {
      setState(() {});
    });

    // Initial load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final currentYear = authProvider.currentTahunAjar;
      print('📍 [OperatorScreen] InitState - Current tahun ajar: $currentYear');
      
      _loadData();
      
      // Tambah listener untuk detect tahun ajar perubahan
      authProvider.addListener(_onYearChanged);
      print('📢 [OperatorScreen] Listener added for tahun ajar changes');
    });
  }

  void _onYearChanged() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final newYear = authProvider.currentTahunAjar;
    
    print('🔔 [OperatorScreen] Year changed detected! Old: $_lastLoadedYear, New: $newYear');
    print('[OperatorScreen] Wali & BK assignments will be cleared for new year');
    
    // Jika tahun berubah, reload data untuk tahun yang baru
    if (newYear != _lastLoadedYear) {
      print('🔄 [OperatorScreen] Tahun berbeda! Triggering _loadData()');
      _loadData();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    // Remove listener saat dispose
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      authProvider.removeListener(_onYearChanged);
      print('📍 [OperatorScreen] Listener removed on dispose');
    } catch (e) {
      print('[OperatorScreen] Could not remove listener: $e');
    }
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final currentYear = authProvider.currentTahunAjar;
      
      print('[OperatorScreen._loadData] Starting load for year: $currentYear');

      // Clear data lama sebelum load yang baru (penting untuk tahun baru!)
      setState(() {
        _guruList = [];
        _siswList = [];
        _orangtuaList = []; // Clear orangtua data
        _allKelasFromDB = []; // Clear kelas dari DB
        _guruRoles = {};
        _guruWaliAssignments = {}; // Kosong wali assignments untuk tahun baru
        _guruBKAssignments = {}; // Kosong BK assignments untuk tahun baru
        _selectedStudentIds.clear();
        _selectAll = false;
        _selectedClassFilter = null; // Reset class filter
        _searchQuery = ''; // Reset search
        print('[OperatorScreen._loadData] Data cleared for new year');
        print('[OperatorScreen._loadData] Wali & BK classes cleared - ready for reassignment');
      });

      // fetch in parallel
      print('[OperatorScreen._loadData] Fetching data in parallel...');
      final results = await Future.wait([
        SupabaseService.getGurus(),
        SupabaseService.getStudentsByYear(currentYear),
        SupabaseService.getAllGuruRolesByYear(currentYear),
        SupabaseService.getAllWaliAssignmentsByYear(currentYear),
        SupabaseService.getAllBKAssignmentsByYear(currentYear),
        SupabaseService.getTahunAjaran(),
        SupabaseService.getAllKelas(), // Fetch semua kelas dari database
        SupabaseService.getOrangtua(), // Fetch orangtua
      ]);

      // ===== AMBIL DATA =====
      List<AppUser> guru = results[0] as List<AppUser>;
      List<Student> siswa = results[1] as List<Student>;
      List<GuruRole> allGuruRoles = results[2] as List<GuruRole>;
      List<Map<String, dynamic>> allWali = results[3] as List<Map<String, dynamic>>;
      List<Map<String, dynamic>> allBK = results[4] as List<Map<String, dynamic>>;
      List<String> tahunMaster = results[5] as List<String>;
      List<Kelas> allKelas = results[6] as List<Kelas>;
      List orangtua = results[7] as List;

      // ===== SORTING GURU SECARA ASCENDING (A-Z) case-insensitive =====
      guru.sort((a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()));

      print('[OperatorScreen._loadData] Fetched: ${guru.length} guru, ${siswa.length} siswa, ${allGuruRoles.length} roles, ${orangtua.length} orangtua');

      // build role map - hanya untuk tahun ini! (other years tidak diinclude)
      final Map<String, List<GuruRole>> guruRoleMap = {};
      for (final role in allGuruRoles) {
        guruRoleMap.putIfAbsent(role.guruId, () => []).add(role);
      }

      final Map<String, List<Map<String, dynamic>>> guruWaliMap = {};
      for (final w in allWali) {
        final id = w['guru_id'];
        if (id != null) guruWaliMap.putIfAbsent(id, () => []).add(w);
      }
      final Map<String, List<Map<String, dynamic>>> guruBKMap = {};
      for (final b in allBK) {
        final id = b['guru_id'];
        if (id != null) guruBKMap.putIfAbsent(id, () => []).add(b);
      }

      if (mounted) {
        setState(() {
          _guruList = guru;
          _siswList = siswa;
          _orangtuaList = orangtua; // Store orangtua list
          _allKelasFromDB = allKelas; // Store semua kelas dari database
          _guruRoles = guruRoleMap;
          _guruWaliAssignments = guruWaliMap; // Assign wali untuk tahun: $currentYear
          _guruBKAssignments = guruBKMap; // Assign BK untuk tahun: $currentYear
          _availableTahunAjar = tahunMaster;
          _lastLoadedYear = currentYear; // Track tahun yang sudah di-load
          print('[OperatorScreen._loadData] Data for year: $currentYear');
          print('   - Guru: ${guru.length}');
          print('   - Siswa: ${siswa.length}');
          print('   - Roles: ${guruRoleMap.length}');
          print('   - Wali assignments: ${guruWaliMap.length} guru(s)');
          for (var entry in guruWaliMap.entries) {
            print('     → Guru: ${entry.key} = ${entry.value.length} kelas');
          }
          print('   - BK assignments: ${guruBKMap.length} guru(s)');
          for (var entry in guruBKMap.entries) {
            print('     → Guru: ${entry.key} = ${entry.value.length} kelas');
          }
          if (currentYear.isNotEmpty) {
            _selectedTahunAjar = currentYear;
          } else if (_availableTahunAjar.isNotEmpty) {
            _selectedTahunAjar = _availableTahunAjar.first;
          }
          _selectedStudentIds.clear();
          _selectAll = false;
          print('[OperatorScreen._loadData] State updated for year: $currentYear');
        });
        _invalidateAllCaches(); // Invalidate caches setelah data berubah
      }
    } catch (e) {
      print('[ERROR] [OperatorScreen._loadData] Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        print('[OperatorScreen._loadData] Load complete');
      }
    }
  }

  // ===== CACHED GETTERS untuk optimize performance =====

  // Filter guru berdasarkan pencarian
  List<AppUser> get _filteredGuru {
    if (_searchQuery != _lastSearchQueryCache || !_guruCacheValid) {
      if (_searchQuery.isEmpty) {
        _cachedFilteredGuru = _guruList;
      } else {
        final q = _searchQuery.toLowerCase();
        _cachedFilteredGuru = _guruList.where((g) =>
            g.nama.toLowerCase().contains(q) ||
            g.email.toLowerCase().contains(q)).toList();
      }
      _lastSearchQueryCache = _searchQuery;
      _guruCacheValid = true;
    }
    return _cachedFilteredGuru;
  }

  // Filter siswa berdasarkan pencarian
  List<Student> get _filteredSiswa {
    if (_searchQuery != _lastSearchQueryCache || !_siswaCacheValid) {
      if (_searchQuery.isEmpty) {
        _cachedFilteredSiswa = _siswList;
      } else {
        final q = _searchQuery.toLowerCase();
        _cachedFilteredSiswa = _siswList.where((s) =>
            s.namaLengkap.toLowerCase().contains(q) ||
            s.nisn.contains(_searchQuery)).toList();
      }
      _lastSearchQueryCache = _searchQuery;
      _siswaCacheValid = true;
    }
    return _cachedFilteredSiswa;
  }

  // Filter siswa berdasarkan tahun ajar yang dipilih saat login
  List<Student> get _filteredSiswaByTahun {
    if (_lastClassFilterCache != _selectedClassFilter || !_siswaTahunCacheValid) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final currentYear = authProvider.currentTahunAjar;
      var results = _filteredSiswa.where((s) => s.tahunPelajaran == currentYear).toList();
      
      // Filter by selected class jika ada
      if (_selectedClassFilter != null && _selectedClassFilter!.isNotEmpty) {
        results = results.where((s) => s.kelas == _selectedClassFilter).toList();
      }
      
      // sort by kelas alphabetically so siswa tab groups by class
      results.sort((a, b) => a.kelas.compareTo(b.kelas));
      _cachedFilteredSiswaByTahun = results;
      _lastClassFilterCache = _selectedClassFilter;
      _siswaTahunCacheValid = true;
    }
    return _cachedFilteredSiswaByTahun;
  }

  // Get list kelas yang available (dari database master kelas + dari siswa)
  List<String> get _availableClasses {
    if (!_classesCacheValid) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final currentYear = authProvider.currentTahunAjar;
      
      // Ambil dari master kelas database
      final masterClasses = _allKelasFromDB.map((k) => k.namaKelas).toSet();
      
      // Ambil dari siswa di tahun ini
      final siswaClasses = _siswList
          .where((s) => s.tahunPelajaran == currentYear)
          .map((s) => s.kelas)
          .toSet();
      
      // Gabungkan keduanya
      final allClasses = {...masterClasses, ...siswaClasses}.toList();
      allClasses.sort();
      _cachedAvailableClasses = allClasses;
      _classesCacheValid = true;
    }
    return _cachedAvailableClasses;
  }

  // Filter orangtua berdasarkan pencarian
  List<dynamic> get _filteredOrangtua {
    if (_searchQuery != _lastSearchQueryCache || !_orangtuaCacheValid) {
      if (_searchQuery.isEmpty) {
        _cachedFilteredOrangtua = _orangtuaList;
      } else {
        final q = _searchQuery.toLowerCase();
        _cachedFilteredOrangtua = _orangtuaList.where((o) =>
            (o['nama'] as String).toLowerCase().contains(q) ||
            (o['email'] as String).toLowerCase().contains(q)).cast<dynamic>().toList();
      }
      _lastSearchQueryCache = _searchQuery;
      _orangtuaCacheValid = true;
    }
    return _cachedFilteredOrangtua;
  }

  // Invalidate semua caches ketika data berubah
  void _invalidateAllCaches() {
    _guruCacheValid = false;
    _siswaCacheValid = false;
    _siswaTahunCacheValid = false;
    _orangtuaCacheValid = false;
    _classesCacheValid = false;
    _lastSearchQueryCache = '';
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      body: Container(
        decoration: _contentGradient,
        child: Column(
          children: [
            // AppBar dengan enhanced header
            Container(
              color: Colors.blue.shade700,
              child: Column(
                children: [
                  // Header utama - Enhanced dengan judul lebih besar
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 12 : 20,
                      vertical: isMobile ? 12 : 16,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Logo dan title - Vertical layout untuk mobile
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Judul utama - Lebih besar dan bold
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.admin_panel_settings,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Panel Operator',
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      // Subtitle dengan tahun ajar
                                      Consumer<AuthProvider>(
                                        builder: (context, authProvider, _) => Text(
                                          'Tahun: ${authProvider.currentTahunAjar}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.white.withOpacity(0.85),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Menu options
                        PopupMenuButton(
                          icon: const Icon(Icons.more_vert, color: Colors.white, size: 24),
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              child: const Text('Tahun Ajaran'),
                              onTap: () {
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                                  ),
                                  builder: (context) {
                                    return Scaffold(
                                      appBar: AppBar(
                                        title: const Text('Tahun Ajaran & History'),
                                        centerTitle: true,
                                        backgroundColor: Colors.blue.shade700,
                                        leading: IconButton(
                                          icon: const Icon(Icons.close),
                                          onPressed: () => Navigator.pop(context),
                                        ),
                                      ),
                                      body: _buildTahunAjaranHistoryTab(),
                                    );
                                  },
                                );
                              },
                            ),
                            PopupMenuItem(
                              child: const Text('Profil'),
                              onTap: () {
                                Navigator.of(context).push(MaterialPageRoute(
                                  builder: (_) => const OperatorProfileScreen(),
                                ));
                              },
                            ),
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
                  ),
                ],
              ),
            ),
            // Search bar yang conditional
            if (_tabController.index == 0 || _tabController.index == 1)
              Container(
                color: Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 12 : 16,
                  vertical: 10,
                ),
                child: TextField(
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                    _invalidateAllCaches(); // Invalidate caches when search changes
                  },
                  decoration: InputDecoration(
                    hintText: _tabController.index == 0 ? 'Cari guru atau orangtua...' : 'Cari siswa...',
                    hintStyle: const TextStyle(fontSize: 14),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
            // Content area
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        _buildGuruTab(),
                        _buildSiswaTab(),
                        Consumer<AuthProvider>(
                          builder: (context, authProvider, _) => 
                            KelasManagementScreen(tahunAjar: authProvider.currentTahunAjar),
                        ),
                        const ViolationManagementScreen(),
                        _buildLaporanTab(),
                      ],
                    ),
            ),
          ],
        ),
      ),
      // Bottom Navigation TabBar
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.blue.shade700,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SizedBox(
          height: isMobile ? 60 : 64,
          child: TabBar(
            controller: _tabController,
            isScrollable: false,
            indicatorColor: Colors.white,
            indicatorWeight: 4,
            indicatorSize: TabBarIndicatorSize.tab,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            labelPadding: const EdgeInsets.symmetric(horizontal: 0),
            labelStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
            unselectedLabelStyle: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
            tabs: [
              Tab(
                icon: Icon(Icons.people, size: isMobile ? 24 : 26),
                text: 'Guru',
                iconMargin: const EdgeInsets.only(bottom: 4),
              ),
              Tab(
                icon: Icon(Icons.school, size: isMobile ? 24 : 26),
                text: 'Siswa',
                iconMargin: const EdgeInsets.only(bottom: 4),
              ),
              Tab(
                icon: Icon(Icons.class_, size: isMobile ? 24 : 26),
                text: 'Kelas',
                iconMargin: const EdgeInsets.only(bottom: 4),
              ),
              Tab(
                icon: Icon(Icons.assignment_late, size: isMobile ? 24 : 26),
                text: 'Pelanggaran',
                iconMargin: const EdgeInsets.only(bottom: 4),
              ),
              Tab(
                icon: Icon(Icons.bar_chart, size: isMobile ? 24 : 26),
                text: 'Laporan',
                iconMargin: const EdgeInsets.only(bottom: 4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== GURU TAB ====================

  Widget _buildGuruTab() {
    final isMobile = MediaQuery.of(context).size.width < 600;
    
    // Hanya tampilkan list guru
    List<dynamic> displayItems = _filteredGuru;

    return Stack(
      children: [
        Column(
          children: [
            // List Guru
            Expanded(
              child: displayItems.isEmpty
                  ? _buildEmptyState('Tidak ada guru', Icons.people_outline)
                  : RepaintBoundary(
                      child: ListView.builder(
                        padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 16, vertical: 12),
                        itemCount: displayItems.length,
                        itemBuilder: (context, index) {
                          final item = displayItems[index];
                          if (item is AppUser) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _buildGuruListItem(item),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
            ),
          ],
        ),
        // Hanya tombol tambah guru
        Positioned(
          bottom: 24,
          right: 24,
          child: FloatingActionButton.extended(
            onPressed: _showAddGuruDialog,
            icon: const Icon(Icons.person_add),
            label: const Text('Guru'),
            backgroundColor: Colors.green,
            heroTag: 'addGuru',
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, bool selected, VoidCallback onTap, Color color) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      backgroundColor: color.withOpacity(0.1),
      selectedColor: color.withOpacity(0.3),
      labelStyle: TextStyle(
        color: selected ? color : Colors.grey.shade600,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? color : Colors.grey.shade300,
          width: selected ? 2 : 1,
        ),
      ),
    );
  }

  Widget _buildGuruListItem(AppUser guru) {
    final roles = _guruRoles[guru.id] ?? [];
    final waliClasses = _guruWaliAssignments[guru.id] ?? [];
    final bkClasses = _guruBKAssignments[guru.id] ?? [];

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: InkWell(
        onTap: () => _showGuruActionsDialog(guru),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.blue.shade700,
                child: Text(
                  guru.nama.isNotEmpty ? guru.nama[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name and email
                    Text(
                      guru.nama,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      guru.email,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    // Roles
                    if (roles.isNotEmpty)
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: roles.map((role) => _buildRoleChipSmall(role)).toList(),
                      )
                    else
                      _buildClassChip('Belum ada role', Colors.orange, small: true),
                    // Wali assignments
                    if (waliClasses.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: waliClasses
                            .map((w) {
                              // Extract class name from nested structure
                              String className = 'Kelas';
                              try {
                                if (w['kelas_tahun'] != null && w['kelas_tahun']['kelas'] != null) {
                                  className = w['kelas_tahun']['kelas']['nama_kelas'] ?? 'Kelas';
                                } else if (w['kelas'] != null) {
                                  className = w['kelas']; // fallback
                                }
                              } catch (e) {
                                print('Error extracting kelas name: $e');
                              }
                              return _buildClassChip('👩‍🏫 $className', Colors.blue, small: true);
                            })
                            .toList(),
                      ),
                    ] else if (roles.any((r) => r.role == 'wali_kelas')) ...[
                      const SizedBox(height: 4),
                      _buildClassChip('👩‍🏫 Belum Ada', Colors.blue.shade200, small: true),
                    ],
                    // BK assignments
                    if (bkClasses.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: bkClasses
                            .map((b) {
                              // Extract class name from nested structure
                              String className = 'Kelas';
                              try {
                                if (b['kelas_tahun'] != null && b['kelas_tahun']['kelas'] != null) {
                                  className = b['kelas_tahun']['kelas']['nama_kelas'] ?? 'Kelas';
                                } else if (b['kelas'] != null) {
                                  className = b['kelas']; // fallback
                                }
                              } catch (e) {
                                print('Error extracting kelas name: $e');
                              }
                              return _buildClassChip('💼 $className', Colors.red, small: true);
                            })
                            .toList(),
                      ),
                    ] else if (roles.any((r) => r.role == 'bk')) ...[
                      const SizedBox(height: 4),
                      _buildClassChip('💼 Belum Ada', Colors.red.shade200, small: true),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Action icon
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey.shade400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGuruCard(AppUser guru) {
    final roles = _guruRoles[guru.id] ?? [];
    final waliClasses = _guruWaliAssignments[guru.id] ?? [];
    final bkClasses = _guruBKAssignments[guru.id] ?? [];

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: InkWell(
        onTap: () => _showGuruActionsDialog(guru),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Avatar centered
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.blue.shade700,
                child: Text(
                  guru.nama.isNotEmpty ? guru.nama[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Name centered
              Text(
                guru.nama,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              // Email smaller
              Text(
                guru.email,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 9,
                  color: Colors.grey.shade600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              // Roles badges - grid friendly
              if (roles.isNotEmpty)
                Wrap(
                  spacing: 3,
                  runSpacing: 3,
                  alignment: WrapAlignment.center,
                  children: roles.map((role) => _buildRoleChip(role)).toList(),
                )
              else
                _buildClassChip('Belum ada role', Colors.orange, small: true),
              const SizedBox(height: 6),
              // Wali assignments
              if (waliClasses.isNotEmpty)
                Wrap(
                  spacing: 3,
                  runSpacing: 3,
                  alignment: WrapAlignment.center,
                  children: waliClasses
                      .map((w) => _buildClassChip('👩‍🏫 ${w['kelas']}', Colors.blue, small: true))
                      .toList(),
                )
              else if (roles.any((r) => r.role == 'wali_kelas'))
                _buildClassChip('👩‍🏫 Belum Ada', Colors.blue.shade200, small: true),
              if (waliClasses.isNotEmpty || roles.any((r) => r.role == 'wali_kelas'))
                const SizedBox(height: 4),
              // BK assignments
              if (bkClasses.isNotEmpty)
                Wrap(
                  spacing: 3,
                  runSpacing: 3,
                  alignment: WrapAlignment.center,
                  children: bkClasses
                      .map((b) => _buildClassChip('💼 ${b['kelas']}', Colors.red, small: true))
                      .toList(),
                )
              else if (roles.any((r) => r.role == 'bk'))
                _buildClassChip('💼 Belum Ada', Colors.red.shade200, small: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleChip(GuruRole role) {
    Color color;
    String label;
    String icon;
    switch (role.role) {
      case 'bk':
        color = Colors.purple;
        label = 'BK';
        icon = '💼';
        break;
      case 'wali_kelas':
        color = Colors.blue;
        label = 'WALI KELAS';
        icon = '👩‍🏫';
        break;
      case 'ketertiban':
        color = Colors.red;
        label = 'KETERTIBAN';
        icon = '🛡️';
        break;
      case 'mapel':
      default:
        color = Colors.green;
        label = 'MAPEL';
        icon = '📚';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        '$icon $label',
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildRoleChipSmall(GuruRole role) {
    Color color;
    String label;
    String icon;
    switch (role.role) {
      case 'bk':
        color = Colors.purple;
        label = 'BK';
        icon = '💼';
        break;
      case 'wali_kelas':
        color = Colors.blue;
        label = 'WALI KELAS';
        icon = '👩‍🏫';
        break;
      case 'ketertiban':
        color = Colors.red;
        label = 'KETERTIBAN';
        icon = '🛡️';
        break;
      case 'mapel':
      default:
        color = Colors.green;
        label = 'MAPEL';
        icon = '📚';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        '$icon $label',
        style: TextStyle(
          fontSize: 9,
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildClassChip(String text, Color color, {bool small = false}) {
    final fontSize = small ? 9.0 : 11.0;
    final padding = small 
      ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
      : const EdgeInsets.symmetric(horizontal: 8, vertical: 4);
    
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: fontSize,
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ==================== SISWA TAB ====================

  Widget _buildSiswaTab() {
    final isMobile = MediaQuery.of(context).size.width < 600;
    final filteredByTahun = _filteredSiswaByTahun;
    final availableClasses = _availableClasses;

    return Stack(
      children: [
        Column(
          children: [
            // Class Filter Badges
            if (availableClasses.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(
                  children: [
                    // "Semua" badge
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('Semua Kelas'),
                        selected: _selectedClassFilter == null,
                        onSelected: (selected) {
                          setState(() {
                            _selectedClassFilter = null;
                            _selectAll = false;
                            _selectedStudentIds.clear();
                          });
                          _invalidateAllCaches();
                        },
                        backgroundColor: Colors.grey.shade100,
                        selectedColor: Colors.blue.shade100,
                      ),
                    ),
                    // Class badges
                    ...availableClasses.map((kelas) {
                      final isSelected = _selectedClassFilter == kelas;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(kelas),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedClassFilter = kelas;
                              } else {
                                _selectedClassFilter = null;
                              }
                              _selectAll = false;
                              _selectedStudentIds.clear();
                            });
                            _invalidateAllCaches();
                          },
                          backgroundColor: Colors.grey.shade100,
                          selectedColor: Colors.blue.shade200,
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
            // Checkbox all
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Checkbox(
                    value: _selectAll,
                    onChanged: filteredByTahun.isEmpty
                        ? null
                        : (value) {
                            setState(() {
                              _selectAll = value ?? false;
                              if (_selectAll) {
                                _selectedStudentIds = filteredByTahun.map((s) => s.id).toSet();
                              } else {
                                _selectedStudentIds.clear();
                              }
                            });
                          },
                  ),
                  const Text('All'),
                ],
              ),
            ),
            // Tombol aksi jika ada yang dipilih
            if (_selectedStudentIds.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _showChangeTahunDialog,
                            icon: const Icon(Icons.calendar_month),
                            label: Text('Tahun (${_selectedStudentIds.length})'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _showChangeKelasDialog,
                            icon: const Icon(Icons.class_),
                            label: Text('Kelas (${_selectedStudentIds.length})'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            // Daftar siswa - Responsive list
            Expanded(
              child: filteredByTahun.isEmpty
                  ? _buildEmptyState('Tidak ada siswa', Icons.school_outlined)
                  : RepaintBoundary(
                      child: ListView.builder(
                        padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 16, vertical: 12),
                        itemCount: filteredByTahun.length,
                        itemBuilder: (context, index) {
                          final siswa = filteredByTahun[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _buildSiswaListItem(siswa, isSelected: _selectedStudentIds.contains(siswa.id)),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
        // Button Tambah Siswa - Floating di kanan bawah, hanya di tab siswa
        Positioned(
          bottom: 24,
          right: 24,
          child: Material(
            borderRadius: BorderRadius.circular(50),
            elevation: 6,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(50),
                gradient: LinearGradient(
                  colors: [
                    Colors.blue.shade300,
                    Colors.blue.shade200,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.shade300.withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: InkWell(
                onTap: _showAddSiswaDialog,
                borderRadius: BorderRadius.circular(50),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.person_add,
                        color: Colors.blue.shade800,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Tambah Siswa',
                        style: TextStyle(
                          color: Colors.blue.shade800,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSiswaListItem(Student siswa, {bool isSelected = false}) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: InkWell(
        onTap: () {
          setState(() {
            if (_selectedStudentIds.contains(siswa.id)) {
              _selectedStudentIds.remove(siswa.id);
            } else {
              _selectedStudentIds.add(siswa.id);
            }
            _selectAll = _selectedStudentIds.length == _filteredSiswaByTahun.length;
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Checkbox
              Checkbox(
                value: isSelected,
                onChanged: (value) {
                  setState(() {
                    if (value == true) {
                      _selectedStudentIds.add(siswa.id);
                    } else {
                      _selectedStudentIds.remove(siswa.id);
                    }
                    _selectAll = _selectedStudentIds.length == _filteredSiswaByTahun.length;
                  });
                },
              ),
              // Avatar
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.green.shade700,
                child: Text(
                  siswa.namaLengkap.isNotEmpty ? siswa.namaLengkap[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name
                    Text(
                      siswa.namaLengkap,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    // NIS and Kelas
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'NIS: ${siswa.nisn}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            siswa.kelas,
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.blue.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (siswa.tahunPelajaran != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        'Tahun: ${siswa.tahunPelajaran}',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.purple.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (siswa.namaWali != null && siswa.namaWali!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        'Wali: ${siswa.namaWali}',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.orange.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (siswa.noTeleponWali != null && siswa.noTeleponWali!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        'Telp Wali: ${siswa.noTeleponWali}',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.orange.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Menu
              PopupMenuButton(
                icon: Icon(
                  Icons.more_vert,
                  size: 18,
                  color: Colors.grey.shade600,
                ),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    child: const Text('Edit'),
                    onTap: () => _showEditSiswaDialog(siswa),
                  ),
                  PopupMenuItem(
                    child: const Text('Hapus', style: TextStyle(color: Colors.red)),
                    onTap: () => _deleteSiswa(siswa),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSiswaCard(Student siswa, {bool isSelected = false}) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: InkWell(
        onTap: () {
          setState(() {
            if (_selectedStudentIds.contains(siswa.id)) {
              _selectedStudentIds.remove(siswa.id);
            } else {
              _selectedStudentIds.add(siswa.id);
            }
            _selectAll = _selectedStudentIds.length == _filteredSiswaByTahun.length;
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Checkbox at top
              Align(
                alignment: Alignment.topRight,
                child: Checkbox(
                  value: isSelected,
                  onChanged: (value) {
                    setState(() {
                      if (value == true) {
                        _selectedStudentIds.add(siswa.id);
                      } else {
                        _selectedStudentIds.remove(siswa.id);
                      }
                      _selectAll = _selectedStudentIds.length == _filteredSiswaByTahun.length;
                    });
                  },
                ),
              ),
              // Avatar centered
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.green.shade700,
                child: Text(
                  siswa.namaLengkap.isNotEmpty ? siswa.namaLengkap[0].toUpperCase() : '?',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
              const SizedBox(height: 8),
              // Nama centered
              Text(
                siswa.namaLengkap,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              // NIS & Kelas - smaller
              Text(
                'NIS: ${siswa.nisn}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                'Kelas: ${siswa.kelas}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (siswa.tahunPelajaran != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Tahun: ${siswa.tahunPelajaran}',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 9, color: Colors.purple.shade600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              const SizedBox(height: 8),
              // Menu button
              PopupMenuButton(
                icon: const Icon(Icons.more_vert, size: 18),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    child: const Text('Edit'),
                    onTap: () => _showEditSiswaDialog(siswa),
                  ),
                  PopupMenuItem(
                    child: const Text('Hapus', style: TextStyle(color: Colors.red)),
                    onTap: () => _deleteSiswa(siswa),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showChangeKelasDialog() {
    String? selectedClass = _availableClasses.isNotEmpty ? _availableClasses.first : null;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Ubah Kelas'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Ubah kelas untuk ${_selectedStudentIds.length} siswa ke:'),
              const SizedBox(height: 16),
              DropdownButton<String>(
                value: selectedClass,
                isExpanded: true,
                items: _availableClasses.map((kelas) {
                  return DropdownMenuItem(
                    value: kelas,
                    child: Text(kelas),
                  );
                }).toList(),
                onChanged: (value) {
                  setStateDialog(() {
                    selectedClass = value;
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: selectedClass == null
                  ? null
                  : () async {
                      Navigator.pop(context);
                      final ids = _selectedStudentIds.toList();
                      if (selectedClass != null) {
                        final count = await SupabaseService.updateBulkStudentClass(ids, selectedClass!);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('✓ $count siswa diubah kelas menjadi $selectedClass'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      }
                      _loadData(); // reload
                    },
              child: const Text('Ubah Kelas'),
            ),
          ],
        ),
      ),
    );
  }

  void _showChangeTahunDialog() {
    String? selectedYear = _availableTahunAjar.isNotEmpty ? _availableTahunAjar.first : null;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Ubah Tahun Pelajaran'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Pindahkan ${_selectedStudentIds.length} siswa ke tahun pelajaran:'),
              const SizedBox(height: 16),
              DropdownButton<String>(
                value: selectedYear,
                isExpanded: true,
                items: _availableTahunAjar.map((year) {
                  return DropdownMenuItem(
                    value: year,
                    child: Text(year),
                  );
                }).toList(),
                onChanged: (value) {
                  setStateDialog(() {
                    selectedYear = value;
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: selectedYear == null
                  ? null
                  : () async {
                      Navigator.pop(context);
                      final ids = _selectedStudentIds.toList();
                      if (selectedYear != null) {
                        final count = await SupabaseService.updateBulkStudentTahunPelajaran(ids, selectedYear!);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('✓ $count siswa dipindahkan ke tahun $selectedYear'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      }
                      _loadData(); // reload
                    },
              child: const Text('Ubah Tahun'),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== LAPORAN TAB ====================

  Widget _buildLaporanTab() {
    final violationProvider = context.watch<ViolationProvider>();
    final reports = violationProvider.getEnhancedReports();
    final dateFormat = DateFormat('dd MMM yyyy', 'id_ID');

    if (reports.isEmpty) {
      return _buildEmptyState('Belum ada laporan', Icons.report_off);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: reports.length,
      itemBuilder: (context, index) {
        final report = reports[index];
        return Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row: Status, Nama, Kelas
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Status badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.green),
                            ),
                            child: const Text(
                              'Selesai',
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Nama Siswa
                          Text(
                            report['namaStudent'],
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Kelas
                          Text(
                            'Kelas: ${report['kelas']}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Avatar
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.purple.shade100,
                      child: Text(
                        report['namaStudent'][0].toUpperCase(),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                          fontSize: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),
                // Tindakan & Tanggal row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tindakan',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              report['jenisTindakan'],
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.orange.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tanggal',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            dateFormat.format(report['tanggalTindakan']),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // BK Info
                Text(
                  'Penanganan: ${report['guruBkNama']}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.purple.shade600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                // Delete button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _showDeleteLaporanConfirmation(report['violationId'], report['namaStudent']),
                    icon: const Icon(Icons.delete, size: 14),
                    label: const Text('Hapus Laporan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade500,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8),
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

  // ==================== ORANGTUA TAB ====================

  Widget _buildOrangtuaListItem(Map<String, dynamic> orangtua) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    final nama = orangtua['nama'] ?? '';
    final email = orangtua['email'] ?? '';
    final phone = orangtua['phone'] ?? '-';
    final hubungan = orangtua['hubungan_dengan_siswa'] ?? 'Orang Tua';

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Nama & Menu
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nama,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          hubungan,
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.blue.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      _showEditOrangtuaDialog(orangtua);
                    } else if (value == 'delete') {
                      _showDeleteOrangtuaConfirmation(orangtua['id'], nama);
                    } else if (value == 'siswa') {
                      _showOrangtuaSiswaDialog(orangtua['id'], nama);
                    }
                  },
                  itemBuilder: (BuildContext context) => [
                    const PopupMenuItem(
                      value: 'siswa',
                      child: Row(
                        children: [
                          Icon(Icons.school, size: 18),
                          SizedBox(width: 8),
                          Text('Cari Siswa'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit, size: 18),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, size: 18, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Hapus', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 12),
            // Contact Info
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Email',
                        style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        style: const TextStyle(fontSize: 11),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No. Telepon',
                        style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        phone,
                        style: const TextStyle(fontSize: 11),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==================== TAHUN AJARAN & HISTORY TAB ====================

  Widget _buildTahunAjaranHistoryTab() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          // Inner TabBar
          Container(
            color: Colors.grey.shade100,
            child: TabBar(
              isScrollable: true,
              labelColor: Colors.blue.shade700,
              unselectedLabelColor: Colors.grey.shade600,
              indicatorColor: Colors.blue.shade700,
              indicatorWeight: 3,
              tabs: const [
                Tab(icon: Icon(Icons.calendar_month), text: 'Tahun Ajaran'),
                Tab(icon: Icon(Icons.history), text: 'History Roles'),
              ],
            ),
          ),
          // Inner TabBarView
          Expanded(
            child: TabBarView(
              children: [
                _buildTahunAjaranContent(),
                _buildHistoryGuruContent(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTahunAjaranContent() {
    final TextEditingController tahunController = TextEditingController();
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Form Input Tahun
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tambah Tahun Ajaran Baru',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: tahunController,
                    decoration: InputDecoration(
                      hintText: 'Contoh: 2025/2026',
                      prefixIcon: Icon(Icons.calendar_month, color: Colors.grey.shade600),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final tahunBaru = tahunController.text.trim();
                        if (tahunBaru.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Input tidak boleh kosong')),
                          );
                          return;
                        }
                        if (!RegExp(r'^\d{4}/\d{4}$').hasMatch(tahunBaru)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Format: YYYY/YYYY')),
                          );
                          return;
                        }
                        if (_availableTahunAjar.contains(tahunBaru)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Tahun sudah ada')),
                          );
                          return;
                        }
                        // Simpan ke database
                        final success = await SupabaseService.addTahunAjaran(tahunBaru);
                        if (success) {
                          // Refresh data
                          final tahunMaster = await SupabaseService.getTahunAjaran();
                          setState(() {
                            _availableTahunAjar = tahunMaster;
                            // [FIX] Jangan auto-switch ke tahun baru, tetap di tahun saat ini
                            // _selectedTahunAjar = tahunBaru;
                          });
                          tahunController.clear();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('[OK] Tahun $tahunBaru ditambahkan (tetap di $_selectedTahunAjar)'),
                              backgroundColor: Colors.green,
                            ),
                          );
                          // [FIX] Jangan ubah tahun aktif, biarkan tetap di tahun saat ini
                          // Hanya refresh daftar tahun yang tersedia di database
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Gagal menambah tahun'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Tambah Tahun'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Daftar Tahun
          Expanded(
            child: _availableTahunAjar.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.calendar_month, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text('Belum ada tahun ajaran', style: TextStyle(color: Colors.grey.shade600)),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _availableTahunAjar.length,
                    itemBuilder: (context, index) {
                      final tahun = _availableTahunAjar[index];
                      final isActive = tahun == _selectedTahunAjar;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        elevation: isActive ? 4 : 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          leading: Icon(
                            Icons.calendar_month,
                            color: isActive ? Colors.green : Colors.grey,
                          ),
                          title: Text(tahun, style: const TextStyle(fontWeight: FontWeight.bold)),
                          trailing: isActive
                              ? Chip(
                                  label: const Text('Aktif', style: TextStyle(fontSize: 11)),
                                  backgroundColor: Colors.green,
                                  labelStyle: const TextStyle(color: Colors.white),
                                )
                              : IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => _showDeleteTahunDialog(tahun),
                                ),
                          onTap: isActive ? null : () {
                            setState(() {
                              _selectedTahunAjar = tahun;
                              _isLoading = true;
                            });
                            context.read<AuthProvider>().changeTahunAjar(tahun);
                            _loadData();
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryGuruContent() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: SupabaseService.getGuruRolesHistory(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.history, size: 64, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text('Belum ada history', style: TextStyle(color: Colors.grey.shade600)),
              ],
            ),
          );
        }
        final history = snapshot.data!;
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: history.length,
          itemBuilder: (context, index) {
            final h = history[index];
            final guruNama = h['guru']?['nama'] ?? 'Guru Tidak Diketahui';
            final changerNama = h['changer']?['nama'] ?? 'System';
            final action = h['action'] as String? ?? '';
            final role = h['role'] as String? ?? '';
            final tahun = h['tahun_pelajaran'] as String? ?? '-';
            final kelasOld = h['kelas_old'] as String?;
            final kelasNew = h['kelas_new'] as String?;
            final changedAt = h['changed_at'] != null
                ? DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(h['changed_at']))
                : '-';

            Color actionColor;
            IconData actionIcon;
            String actionText;
            switch (action) {
              case 'assign':
                actionColor = Colors.green;
                actionIcon = Icons.add_circle;
                actionText = 'Assign';
                break;
              case 'update':
                actionColor = Colors.orange;
                actionIcon = Icons.edit;
                actionText = 'Update';
                break;
              case 'remove':
                actionColor = Colors.red;
                actionIcon = Icons.delete;
                actionText = 'Remove';
                break;
              default:
                actionColor = Colors.grey;
                actionIcon = Icons.info;
                actionText = action;
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 1,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header row: Guru + Action badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                guruNama,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Oleh: $changerNama',
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: actionColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: actionColor),
                          ),
                          child: Row(
                            children: [
                              Icon(actionIcon, color: actionColor, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                actionText,
                                style: TextStyle(
                                  color: actionColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 12, thickness: 0.5),
                    // Details
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Role: $role', style: const TextStyle(fontSize: 12)),
                              Text('Tahun: $tahun', style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                        ),
                        Text(
                          changedAt,
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                          textAlign: TextAlign.right,
                        ),
                      ],
                    ),
                    if (kelasOld != null || kelasNew != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.class_, size: 14, color: Colors.blue.shade700),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${kelasOld ?? '-'} → ${kelasNew ?? '-'}',
                                style: TextStyle(fontSize: 12, color: Colors.blue.shade700),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ==================== DIALOG & FUNGSI LAINNYA ====================

  Future<void> _showDeleteTahunDialog(String tahun) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus Tahun Ajaran'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hapus tahun ajaran "$tahun"?'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                border: Border.all(color: Colors.orange.shade200),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '⚠️ Peringatan:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Semua data untuk tahun $tahun (guru, siswa, kelas, laporan, dll) akan dihapus',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '• Tindakan ini tidak dapat dibatalkan',
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '• Pastikan Anda memiliki backup data terlebih dahulu',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(c, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final success = await SupabaseService.deleteTahunAjaran(tahun);
      if (success && mounted) {
        // Refresh tahun list
        final tahunMaster = await SupabaseService.getTahunAjaran();
        setState(() {
          _availableTahunAjar = tahunMaster;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✓ Tahun ajaran $tahun dihapus'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✗ Gagal menghapus tahun ajaran'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showAddGuruDialog() {
    final emailController = TextEditingController();
    final namaController = TextEditingController();
    final phoneController = TextEditingController();
    bool isBK = false;
    bool isMapel = false;
    bool isKetertiban = false;
    bool isWaliKelas = false;
    String? selectedWaliKelas;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Tambah Guru Baru'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: emailController, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(controller: namaController, decoration: const InputDecoration(labelText: 'Nama Lengkap', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(controller: phoneController, decoration: const InputDecoration(labelText: 'No. Telepon (opsional)', border: OutlineInputBorder())),
                const SizedBox(height: 16),
                const Text('Pilih Role (bisa lebih dari satu):', style: TextStyle(fontWeight: FontWeight.bold)),
                CheckboxListTile(title: const Text('BK'), value: isBK, onChanged: (v) => setState(() => isBK = v ?? false)),
                CheckboxListTile(title: const Text('MAPEL'), value: isMapel, onChanged: (v) => setState(() => isMapel = v ?? false)),
                CheckboxListTile(title: const Text('KETERTIBAN'), value: isKetertiban, onChanged: (v) => setState(() => isKetertiban = v ?? false)),
                CheckboxListTile(
                  title: const Text('WALI KELAS'),
                  value: isWaliKelas,
                  onChanged: (v) => setState(() {
                    isWaliKelas = v ?? false;
                    if (!isWaliKelas) selectedWaliKelas = null;
                  }),
                ),
                // Wali Kelas - dropdown for kelas selection
                if (isWaliKelas) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.blue.shade300),
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.blue.shade50,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pilih Kelas untuk Wali Kelas:',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        DropdownButton<String>(
                          value: selectedWaliKelas,
                          isExpanded: true,
                          hint: const Text('Pilih kelas...'),
                          items: _allKelasFromDB.map((kelas) {
                            return DropdownMenuItem(
                              value: kelas.namaKelas,
                              child: Text(kelas.namaKelas),
                            );
                          }).toList(),
                          onChanged: (v) => setState(() => selectedWaliKelas = v),
                        ),
                        if (selectedWaliKelas != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.check_circle, color: Colors.green.shade600, size: 16),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Wali Kelas: $selectedWaliKelas',
                                    style: TextStyle(fontSize: 11, color: Colors.green.shade700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  color: Colors.blue.shade50,
                  child: const Text('🔐 Password Default: 123456', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                if (emailController.text.isEmpty || namaController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email dan nama wajib diisi')));
                  return;
                }
                if (!_isValidEmail(emailController.text)) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Format email tidak valid')));
                  return;
                }
                if (!isBK && !isMapel && !isKetertiban && !isWaliKelas) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih minimal 1 role')));
                  return;
                }
                // Wali Kelas harus memilih kelas
                if (isWaliKelas && selectedWaliKelas == null) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih kelas untuk Wali Kelas')));
                  return;
                }
                try {
                  final guru = await SupabaseService.createGuru(
                    email: emailController.text.trim(),
                    nama: namaController.text.trim(),
                    phone: phoneController.text.isEmpty ? null : phoneController.text,
                  );
                  if (guru != null && mounted) {
                    final tahunAjar = context.read<AuthProvider>().currentTahunAjar;
                    // Don't pass changedBy - it often causes FK constraint errors
                    if (isBK) await SupabaseService.assignGuruRole(guruId: guru.id, role: 'bk', tahunPelajaran: tahunAjar);
                    if (isMapel) await SupabaseService.assignGuruRole(guruId: guru.id, role: 'mapel', tahunPelajaran: tahunAjar);
                    if (isKetertiban) await SupabaseService.assignGuruRole(guruId: guru.id, role: 'ketertiban', tahunPelajaran: tahunAjar);
                    if (isWaliKelas) await SupabaseService.assignGuruRole(
                      guruId: guru.id,
                      role: 'wali_kelas',
                      tahunPelajaran: tahunAjar,
                      kelasAssigned: selectedWaliKelas,
                    );
                    Navigator.pop(context);
                    _showSuccessDialog(guru);
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
                }
              },
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSuccessDialog(AppUser guru) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('✅ Guru Berhasil Ditambahkan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Email: ${guru.email}'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.amber.shade50,
              child: SelectableText('Password: 123456', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _loadData();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showEditGuruDialog(AppUser guru) {
    final namaController = TextEditingController(text: guru.nama);
    final phoneController = TextEditingController(text: guru.phone ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Data Guru'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: namaController, decoration: const InputDecoration(labelText: 'Nama', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: phoneController, decoration: const InputDecoration(labelText: 'No. Telepon', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              if (namaController.text.isEmpty) return;
              final success = await SupabaseService.updateGuru(guru.id, nama: namaController.text, phone: phoneController.text);
              if (success && mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✓ Data guru diupdate')));
                _loadData();
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showGuruActionsDialog(AppUser guru) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.edit, color: Colors.blue),
            title: const Text('Edit Data'),
            onTap: () {
              Navigator.pop(context);
              _showEditGuruDialog(guru);
            },
          ),
          ListTile(
            leading: const Icon(Icons.lock_reset, color: Colors.orange),
            title: const Text('Reset Password'),
            onTap: () async {
              Navigator.pop(context);
              final confirm = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Reset Password'),
                  content: const Text('Reset password guru ini?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
                    ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Reset')),
                  ],
                ),
              );
              if (confirm == true) {
                final newPass = await SupabaseService.resetGuruPassword(guru.id);
                if (mounted) {
                  if (newPass != null) {
                    showDialog(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Password Baru'),
                        content: SelectableText(newPass, style: const TextStyle(fontWeight: FontWeight.bold)),
                        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Tutup'))],
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal reset password')));
                  }
                }
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.add_circle, color: Colors.green),
            title: const Text('Tambah Role'),
            onTap: () {
              Navigator.pop(context);
              _showTambahRoleDialog(guru);
            },
          ),
          ListTile(
            leading: const Icon(Icons.remove_circle, color: Colors.orange),
            title: const Text('Hapus Role'),
            onTap: () {
              Navigator.pop(context);
              _showHapusRoleDialog(guru);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete, color: Colors.red),
            title: const Text('Hapus Guru'),
            onTap: () async {
              Navigator.pop(context);
              final confirm = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Hapus Guru'),
                  content: const Text('Yakin ingin menghapus?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
                    ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus'), style: ElevatedButton.styleFrom(backgroundColor: Colors.red)),
                  ],
                ),
              );
              if (confirm == true) {
                final success = await SupabaseService.deleteGuru(guru.id);
                if (success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✓ Guru dihapus')));
                  _loadData();
                }
              }
            },
          ),
        ],
      ),
    );
  }

  void _showAddSiswaDialog() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddStudentScreen(
          tahunPelajaran: _selectedTahunAjar,
        ),
      ),
    ).then((_) => _loadSiswa());
  }

  void _showEditSiswaDialog(Student siswa) {
    final namaController = TextEditingController(text: siswa.namaLengkap);
    final kelasController = TextEditingController(text: siswa.kelas);
    final namaWaliController = TextEditingController(text: siswa.namaWali ?? '');
    final noTeleponWaliController = TextEditingController(text: siswa.noTeleponWali ?? '');
    String? selectedJenisKelamin = siswa.jenisKelamin;
    String? selectedTahunPelajaran = siswa.tahunPelajaran;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Siswa'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: namaController, decoration: const InputDecoration(labelText: 'Nama Lengkap')),
              const SizedBox(height: 12),
              TextField(controller: kelasController, decoration: const InputDecoration(labelText: 'Kelas')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: selectedTahunPelajaran,
                decoration: const InputDecoration(labelText: 'Tahun Ajar'),
                items: _generateTahunAjarOptions(),
                onChanged: (v) => selectedTahunPelajaran = v,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: selectedJenisKelamin,
                decoration: const InputDecoration(labelText: 'Jenis Kelamin'),
                items: const [
                  DropdownMenuItem(value: 'Laki-laki', child: Text('Laki-laki')),
                  DropdownMenuItem(value: 'Perempuan', child: Text('Perempuan')),
                ],
                onChanged: (v) => selectedJenisKelamin = v,
              ),
              const SizedBox(height: 12),
              TextField(controller: namaWaliController, decoration: const InputDecoration(labelText: 'Nama Wali')),
              const SizedBox(height: 12),
              TextField(controller: noTeleponWaliController, decoration: const InputDecoration(labelText: 'No. Telepon Wali')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              if (namaController.text.isEmpty || kelasController.text.isEmpty) return;
              final success = await SupabaseService.updateStudent(
                siswa.id,
                namaLengkap: namaController.text,
                kelas: kelasController.text,
                tahunPelajaran: selectedTahunPelajaran,
                jenisKelamin: selectedJenisKelamin,
                namaWali: namaWaliController.text.isEmpty ? null : namaWaliController.text,
                noTeleponWali: noTeleponWaliController.text.isEmpty ? null : noTeleponWaliController.text,
              );
              if (success && mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✓ Siswa diperbarui')));
                _loadData();
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _deleteSiswa(Student siswa) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Siswa'),
        content: Text('Hapus siswa "${siswa.namaLengkap}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final success = await SupabaseService.deleteStudent(siswa.id);
              if (success && mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✓ Siswa dihapus')));
                _loadData();
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showDeleteLaporanConfirmation(String violationId, String studentName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Laporan Tindakan'),
        content: Text(
          'Apakah Anda yakin ingin menghapus laporan tindakan untuk $studentName?\n\nData yang dihapus tidak dapat dipulihkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              // Show loading
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('⏳ Menghapus laporan...'),
                  duration: const Duration(seconds: 2),
                ),
              );
              await _deleteLaporan(violationId, studentName);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showTambahRoleDialog(AppUser guru) {
    // Checklist state untuk roles
    bool addBK = false;
    bool addWaliKelas = false;
    bool addMapel = false;
    bool addKetertiban = false;
    String? selectedKelasWali;
    String? selectedKelasBK;
    bool isProcessing = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Text('Tambah Role - ${guru.nama}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih role yang ingin ditambahkan:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),

                // ===== WALI KELAS =====
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CheckboxListTile(
                          title: const Text('Wali Kelas'),
                          value: addWaliKelas,
                          onChanged: (v) {
                            setStateDialog(() => addWaliKelas = v ?? false);
                          },
                          contentPadding: EdgeInsets.zero,
                        ),
                        if (addWaliKelas) ...[
                          const SizedBox(height: 12),
                          const Text('Pilih Kelas:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          DropdownButton<String>(
                            value: selectedKelasWali,
                            isExpanded: true,
                            hint: const Text('Kelas'),
                            items: _availableClasses.map((kelas) {
                              return DropdownMenuItem(
                                value: kelas,
                                child: Text(kelas),
                              );
                            }).toList(),
                            onChanged: (v) {
                              setStateDialog(() => selectedKelasWali = v);
                            },
                          ),
                          if (selectedKelasWali != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.green.shade200),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.check_circle, color: Colors.green.shade600, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Akan di-assign ke kelas $selectedKelasWali',
                                      style: TextStyle(fontSize: 11, color: Colors.green.shade700),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // ===== BK =====
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CheckboxListTile(
                          title: const Text('BK (Bimbingan Konseling)'),
                          value: addBK,
                          onChanged: (v) {
                            setStateDialog(() => addBK = v ?? false);
                          },
                          contentPadding: EdgeInsets.zero,
                        ),
                        if (addBK) ...[
                          const SizedBox(height: 12),
                          const Text('Pilih Kelas (Opsional):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          DropdownButton<String>(
                            value: selectedKelasBK,
                            isExpanded: true,
                            hint: const Text('Kelas'),
                            items: [
                              const DropdownMenuItem(
                                value: null,
                                child: Text('Tidak ada (BK Umum)'),
                              ),
                              ..._availableClasses.map((kelas) {
                                return DropdownMenuItem(
                                  value: kelas,
                                  child: Text(kelas),
                                );
                              }).toList(),
                            ],
                            onChanged: (v) {
                              setStateDialog(() => selectedKelasBK = v);
                            },
                          ),
                          if (selectedKelasBK != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.blue.shade200),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.check_circle, color: Colors.blue.shade600, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Akan di-assign ke kelas $selectedKelasBK',
                                      style: TextStyle(fontSize: 11, color: Colors.blue.shade700),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ] else if (selectedKelasBK == null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.orange.shade200),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.info, color: Colors.orange.shade600, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'BK Umum (tidak di-assign ke kelas tertentu)',
                                      style: TextStyle(fontSize: 11, color: Colors.orange.shade700),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // ===== MAPEL =====
                Card(
                  child: CheckboxListTile(
                    title: const Text('Mapel (Tidak ada kelas)'),
                    value: addMapel,
                    onChanged: (v) {
                      setStateDialog(() => addMapel = v ?? false);
                    },
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
                const SizedBox(height: 12),

                // ===== KETERTIBAN =====
                Card(
                  child: CheckboxListTile(
                    title: const Text('Ketertiban'),
                    value: addKetertiban,
                    onChanged: (v) {
                      setStateDialog(() => addKetertiban = v ?? false);
                    },
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: ((!addBK && !addWaliKelas && !addMapel && !addKetertiban) ||
                      (addWaliKelas && selectedKelasWali == null) ||
                      isProcessing)
                  ? null
                  : () async {
                      setStateDialog(() => isProcessing = true);
                      final authProvider = context.read<AuthProvider>();
                      final tahun = authProvider.currentTahunAjar;

                      // Create roles yang di-check
                      int createdCount = 0;
                      bool hasError = false;

                      // ===== WALI KELAS =====
                      if (addWaliKelas && selectedKelasWali != null) {
                        try {
                          final created = await SupabaseService.createGuruRole(
                            guru.id,
                            tahun,
                            'wali_kelas',
                            selectedKelasWali,
                          );
                          if (created) {
                            print('✅ [TambahRole] Wali Kelas role created, now assigning to class...');
                            
                            // 1. Cari kelas dari database
                            final allKelas = await SupabaseService.getAllKelas();
                            final kelas = allKelas.firstWhere(
                              (k) => k.namaKelas == selectedKelasWali,
                              orElse: () => throw Exception('Kelas "$selectedKelasWali" tidak ditemukan di database'),
                            );
                            print('📌 [TambahRole] Found kelas: ${kelas.id} (${kelas.namaKelas})');
                            
                            // 2. Cari atau buat kelas_tahun
                            final allKelasTahun = await SupabaseService.getKelasTahunByYear(tahun);
                            KelasTahun? kelasTahun;
                            try {
                              kelasTahun = allKelasTahun.firstWhere((kt) => kt.kelasId == kelas.id);
                            } catch (_) {
                              kelasTahun = null;
                            }
                            
                            if (kelasTahun == null) {
                              print('🔨 [TambahRole] Creating new kelas_tahun...');
                              final newKelasTahun = await SupabaseService.createKelasTahun(
                                kelas.id,
                                tahun,
                              );
                              kelasTahun = newKelasTahun;
                              
                              if (kelasTahun == null) {
                                throw Exception('Gagal membuat kelas_tahun');
                              }
                              print('✅ [TambahRole] kelas_tahun created: ${kelasTahun.id}');
                            } else {
                              print('✅ [TambahRole] kelas_tahun already exists: ${kelasTahun.id}');
                            }
                            
                            // 3. Add wali guru to kelas
                            print('🔗 [TambahRole] Assigning wali guru to kelas...');
                            print('   - KelasTahun ID: ${kelasTahun.id}');
                            print('   - Guru ID: ${guru.id}');
                            final assigned = await SupabaseService.addWaliGuruToKelas(
                              kelasTahun.id,
                              guru.id,
                            );
                            if (assigned) {
                              print('✅ [TambahRole] Wali guru assigned successfully');
                            } else {
                              print('❌ [TambahRole] Failed to assign wali guru');
                              throw Exception('Gagal assign wali guru ke kelas');
                            }
                            createdCount++;
                          }
                        } catch (e) {
                          print('Error creating Wali Kelas: $e');
                          hasError = true;
                        }
                      }

                      // ===== BK =====
                      if (addBK) {
                        try {
                          final created = await SupabaseService.createGuruRole(
                            guru.id,
                            tahun,
                            'bk',
                            selectedKelasBK, // bisa null
                          );
                          if (created) {
                            print('✅ [TambahRole] BK role created');
                            
                            // Jika ada kelas yang dipilih, create assignment
                            if (selectedKelasBK != null && selectedKelasBK!.isNotEmpty) {
                              try {
                                print('🔍 [TambahRole] Looking for kelas: $selectedKelasBK');
                                final allKelas = await SupabaseService.getAllKelas();
                                final kelas = allKelas.firstWhere(
                                  (k) => k.namaKelas == selectedKelasBK,
                                  orElse: () => throw Exception('Kelas "$selectedKelasBK" tidak ditemukan di database'),
                                );
                                print('📌 [TambahRole] Found kelas: ${kelas.id} (${kelas.namaKelas})');
                                
                                // Cari atau buat kelas_tahun
                                final allKelasTahun = await SupabaseService.getKelasTahunByYear(tahun);
                                KelasTahun? kelasTahun;
                                try {
                                  kelasTahun = allKelasTahun.firstWhere((kt) => kt.kelasId == kelas.id);
                                } catch (_) {
                                  kelasTahun = null;
                                }
                                
                                if (kelasTahun == null) {
                                  print('🔨 [TambahRole] Creating new kelas_tahun for BK...');
                                  final newKelasTahun = await SupabaseService.createKelasTahun(
                                    kelas.id,
                                    tahun,
                                  );
                                  kelasTahun = newKelasTahun;
                                  
                                  if (kelasTahun == null) {
                                    throw Exception('Gagal membuat kelas_tahun untuk BK');
                                  }
                                  print('✅ [TambahRole] kelas_tahun created: ${kelasTahun.id}');
                                } else {
                                  print('✅ [TambahRole] kelas_tahun already exists: ${kelasTahun.id}');
                                }
                                
                                print('🔗 [TambahRole] Assigning BK guru to kelas...');
                                print('   - KelasTahun ID: ${kelasTahun.id}');
                                print('   - Guru ID: ${guru.id}');
                                final assigned = await SupabaseService.addBKGuruToKelas(
                                  kelasTahun.id,
                                  guru.id,
                                );
                                if (assigned) {
                                  print('✅ [TambahRole] BK guru assigned successfully');
                                } else {
                                  print('❌ [TambahRole] Failed to assign BK guru');
                                  throw Exception('Gagal assign BK guru ke kelas');
                                }
                              } catch (e) {
                                print('⚠️ [TambahRole] Error assigning BK to kelas: $e');
                              }
                            } else {
                              print('✅ [TambahRole] BK Umum (tidak di-assign ke kelas tertentu)');
                            }
                            createdCount++;
                          }
                        } catch (e) {
                          print('Error creating BK: $e');
                          hasError = true;
                        }
                      }

                      // ===== MAPEL =====
                      if (addMapel) {
                        try {
                          final created = await SupabaseService.createGuruRole(
                            guru.id,
                            tahun,
                            'mapel',
                            null,
                          );
                          if (created) createdCount++;
                        } catch (e) {
                          print('Error creating Mapel: $e');
                          hasError = true;
                        }
                      }

                      // ===== KETERTIBAN =====
                      if (addKetertiban) {
                        try {
                          final created = await SupabaseService.createGuruRole(
                            guru.id,
                            tahun,
                            'ketertiban',
                            null,
                          );
                          if (created) createdCount++;
                        } catch (e) {
                          print('Error creating Ketertiban: $e');
                          hasError = true;
                        }
                      }

                      if (mounted) {
                        if (createdCount > 0) {
                          String message = '✓ $createdCount role ditambahkan untuk ${guru.nama}';
                          if (addWaliKelas && selectedKelasWali != null) {
                            message += '\n👩‍🏫 Wali Kelas: $selectedKelasWali';
                          }
                          if (addBK) {
                            if (selectedKelasBK != null) {
                              message += '\n💼 BK: $selectedKelasBK';
                            } else {
                              message += '\n💼 BK Umum';
                            }
                          }
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(message),
                              backgroundColor: Colors.green,
                              duration: const Duration(seconds: 3),
                            ),
                          );
                          _loadData();
                          Navigator.pop(context);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('✗ Gagal menambahkan role'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          Navigator.pop(context);
                        }
                      }
                    },
              child: const Text('Tambah Role'),
            ),
          ],
        ),
      ),
    );
  }

  void _showHapusRoleDialog(AppUser guru) {
    final roles = _guruRoles[guru.id] ?? [];
    
    if (roles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Guru tidak memiliki role yang bisa dihapus')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus Role - ${guru.nama}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih role yang ingin dihapus:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 16),
              ...roles.map((role) {
                String roleLabel = '';
                String description = '';
                
                switch (role.role) {
                  case 'wali_kelas':
                    roleLabel = '👩‍🏫 Wali Kelas';
                    description = role.kelasAssigned != null ? '(${role.kelasAssigned})' : '';
                    break;
                  case 'bk':
                    roleLabel = '💼 BK (Bimbingan Konseling)';
                    description = role.kelasAssigned != null ? '(${role.kelasAssigned})' : '(Umum)';
                    break;
                  case 'mapel':
                    roleLabel = '📚 Mapel';
                    break;
                  case 'ketertiban':
                    roleLabel = '⚖️ Ketertiban';
                    break;
                  default:
                    roleLabel = role.role;
                }
                
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.red.shade200),
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.red.shade50,
                    ),
                    child: ListTile(
                      title: Text(roleLabel, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: description.isNotEmpty ? Text(description, style: TextStyle(color: Colors.grey.shade600)) : null,
                      trailing: IconButton(
                        icon: Icon(Icons.delete, color: Colors.red.shade600),
                        onPressed: () {
                          Navigator.pop(context);
                          _confirmDeleteRole(guru, role);
                        },
                      ),
                    ),
                  ),
                );
              }).toList(),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteRole(AppUser guru, GuruRole role) async {
    String roleLabel = '';
    switch (role.role) {
      case 'wali_kelas':
        roleLabel = 'Wali Kelas ${role.kelasAssigned}';
        break;
      case 'bk':
        roleLabel = 'BK ${role.kelasAssigned ?? 'Umum'}';
        break;
      case 'mapel':
        roleLabel = 'Mapel';
        break;
      case 'ketertiban':
        roleLabel = 'Ketertiban';
        break;
      default:
        roleLabel = role.role;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Konfirmasi Hapus Role'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hapus role "$roleLabel" dari guru ${guru.nama}?'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                border: Border.all(color: Colors.orange.shade200),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '⚠️ Dampak Sistem:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (role.role == 'wali_kelas') ...[
                    Text('• Guru tidak lagi menjadi wali kelas untuk ${role.kelasAssigned}'),
                    const Text('• Laporan kepribadian dari kelas tersebut tidak akan ditampilkan untuk guru ini'),
                    const Text('• Siswa tidak lagi memiliki wali kelas'),
                  ] else if (role.role == 'bk') ...[
                    const Text('• Guru tidak lagi berperan sebagai BK'),
                    if (role.kelasAssigned != null)
                      Text('• Data bimbingan konseling untuk kelas tersebut tidak lagi terikat guru ini'),
                  ] else if (role.role == 'mapel') ...[
                    const Text('• Guru tidak lagi mengajar mata pelajaran'),
                  ] else if (role.role == 'ketertiban') ...[
                    const Text('• Guru tidak lagi memiliki akses terhadap laporan ketertiban'),
                  ],
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(c, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Hapus Role', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      // Execute delete
      final success = await SupabaseService.deleteGuruRole(role.id);

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✓ Role "$roleLabel" dihapus dari guru ${guru.nama}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
        _loadData();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✗ Gagal menghapus role'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteLaporan(String violationId, String studentName) async {
    try {
      final violationProvider = context.read<ViolationProvider>();
      final authProvider = context.read<AuthProvider>();
      
      // Get user info - ensure we get actual values
      final currentUser = authProvider.currentUser;
      final currentGuruId = currentUser?.id ?? '';
      final userRole = currentUser?.role ?? 'operator'; // Default to operator for admin panel
      
      print('[OperatorScreen._deleteLaporan] Attempting delete:');
      print('   violationId: $violationId');
      print('   studentName: $studentName');
      print('   currentGuruId: \"$currentGuruId\"');
      print('   userRole: \"$userRole\"');
      print('   currentUser: ${currentUser?.email}');

      // Delete the violation/laporan
      final success = await violationProvider.deleteReport(
        violationId,
        currentGuruId,
        userRole,
      );

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '✅ Laporan untuk $studentName berhasil dihapus',
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
          // Refresh data
          final authProvider = context.read<AuthProvider>();
          await violationProvider.loadData(tahunPelajaran: authProvider.currentTahunAjar);
        } else {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ Gagal menghapus laporan'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      print('[ERROR] Error in _deleteLaporan: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }


  // ==================== ORANGTUA METHODS ====================

  void _showAddOrangtuaDialog() {
    // ===== DECLARE CONTROLLERS OUTSIDE TO PREVENT RECREATION =====
    final emailController = TextEditingController();
    final namaController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();
    final pekerjaanController = TextEditingController();
    final studentSearchController = TextEditingController();
    String selectedHubungan = 'Orang Tua';
    Set<String> selectedStudents = {};

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          // Get filtered students - hanya return hasil jika ada query
          List<Student> getFilteredStudents(String query) {
            // Jika query kosong, return empty list (tidak load semua student)
            if (query.isEmpty) return [];
            
            final authProvider = context.read<AuthProvider>();
            final currentYear = authProvider.currentTahunAjar;
            
            // Filter by current year
            var results = _siswList.where((s) => s.tahunPelajaran == currentYear).toList();
            
            final q = query.toLowerCase();
            return results.where((s) =>
                s.namaLengkap.toLowerCase().contains(q) ||
                s.nisn.toLowerCase().contains(q)
            ).toList();
          }

          final filteredStudents = getFilteredStudents(studentSearchController.text);

          return AlertDialog(
            title: const Text('Tambah Orangtua Baru'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: emailController,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: namaController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneController,
                    decoration: const InputDecoration(
                      labelText: 'No. Telepon',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: addressController,
                    decoration: const InputDecoration(
                      labelText: 'Alamat (opsional)',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pekerjaanController,
                    decoration: const InputDecoration(
                      labelText: 'Pekerjaan (opsional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Hubungan dengan Siswa:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  DropdownButton<String>(
                    value: selectedHubungan,
                    isExpanded: true,
                    items: ['Orang Tua', 'Ibu', 'Ayah', 'Wali', 'Kakak', 'Lainnya']
                        .map((h) => DropdownMenuItem(value: h, child: Text(h)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => selectedHubungan = v);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),
                  // Student Selection Section
                  const Text('Pilih Siswa yang Dibimbing:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: studentSearchController,
                    onChanged: (value) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Cari siswa (nama atau NIS)...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: studentSearchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                studentSearchController.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Show student count info (hanya jika ada search)
                  if (studentSearchController.text.isNotEmpty)
                    Text(
                      'Ditemukan ${filteredStudents.length} siswa',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  const SizedBox(height: 8),
                  // Student list - hanya tampilkan jika ada search query
                  if (studentSearchController.text.isEmpty)
                    // Empty state - prompt user untuk search
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          Icon(Icons.search, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text(
                            'Ketik nama atau NIS siswa',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'untuk mulai mencari',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (filteredStudents.isEmpty)
                    // No results state
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          Icon(Icons.search_off, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 8),
                          Text(
                            'Siswa tidak ditemukan',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    )
                  else
                    // List of found students
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 250),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: filteredStudents
                              .map((student) {
                                final isSelected = selectedStudents.contains(student.id);
                                return CheckboxListTile(
                                  value: isSelected,
                                  onChanged: (value) {
                                    setState(() {
                                      if (value == true) {
                                        selectedStudents.add(student.id);
                                      } else {
                                        selectedStudents.remove(student.id);
                                      }
                                    });
                                  },
                                  title: Text(student.namaLengkap),
                                  subtitle: Text('NIS: ${student.nisn} | Kelas: ${student.kelas}'),
                                  contentPadding: EdgeInsets.zero,
                                );
                              })
                              .toList(),
                        ),
                      ),
                    ),
                  if (selectedStudents.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 4,
                      children: selectedStudents.map((studentId) {
                        final student = _siswList.firstWhere(
                          (s) => s.id == studentId,
                          orElse: () => Student(
                            id: '',
                            namaLengkap: '?',
                            nisn: '?',
                            kelas: '?',
                            tahunPelajaran: '?',
                            createdAt: DateTime.now(),
                          ),
                        );
                        return Chip(
                          label: Text('${student.namaLengkap} (${student.nisn})'),
                          onDeleted: () {
                            setState(() => selectedStudents.remove(studentId));
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (emailController.text.isEmpty || namaController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Email dan nama wajib diisi')),
                    );
                    return;
                  }
                  if (!_isValidEmail(emailController.text)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Format email tidak valid')),
                    );
                    return;
                  }
                  if (selectedStudents.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Pilih minimal satu siswa')),
                    );
                    return;
                  }

                  // Get current user
                  final authProvider = context.read<AuthProvider>();
                  final currentUserId = authProvider.currentUser?.id;
                  if (currentUserId == null || currentUserId.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Gagal menambah orangtua: User belum login')), 
                    );
                    return;
                  }

                  Navigator.pop(context);

                  // Show loading
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (c) => const AlertDialog(
                      content: CircularProgressIndicator(),
                    ),
                  );

                  final success = await SupabaseService.addOrangtua(
                    nama: namaController.text.trim(),
                    email: emailController.text.trim(),
                    phone: phoneController.text.isNotEmpty ? phoneController.text.trim() : null,
                    address: addressController.text.isNotEmpty ? addressController.text.trim() : null,
                    pekerjaan: pekerjaanController.text.isNotEmpty ? pekerjaanController.text.trim() : null,
                    hubunganDenganSiswa: selectedHubungan,
                    createdBy: currentUserId,
                  );

                  if (mounted) {
                    Navigator.pop(context); // Close loading

                    if (success) {
                      // TODO: Link orangtua to selected students 
                      // This requires a relationship table in the database
                      // Reload orangtua list
                      final orangtuaList = await SupabaseService.getOrangtua();
                      setState(() => _orangtuaList = orangtuaList);

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('✓ ${namaController.text} ditambahkan untuk ${selectedStudents.length} siswa'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Gagal menambah orangtua')),
                      );
                    }
                  }
                },
                child: const Text('Tambah'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditOrangtuaDialog(Map<String, dynamic> orangtua) {
    final emailController = TextEditingController(text: orangtua['email']);
    final namaController = TextEditingController(text: orangtua['nama']);
    final phoneController = TextEditingController(text: orangtua['phone'] ?? '');
    final addressController = TextEditingController(text: orangtua['address'] ?? '');
    final pekerjaanController = TextEditingController(text: orangtua['pekerjaan'] ?? '');
    String? selectedHubungan = orangtua['hubungan_dengan_siswa'] ?? 'Orang Tua';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Edit Orangtua'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: emailController,
                  decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                  enabled: false,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: namaController,
                  decoration: const InputDecoration(labelText: 'Nama Lengkap', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'No. Telepon', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: addressController,
                  decoration: const InputDecoration(labelText: 'Alamat', border: OutlineInputBorder()),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pekerjaanController,
                  decoration: const InputDecoration(labelText: 'Pekerjaan', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                DropdownButton<String>(
                  value: selectedHubungan,
                  isExpanded: true,
                  items: ['Orang Tua', 'Ibu', 'Ayah', 'Wali', 'Kakak', 'Lainnya']
                      .map((h) => DropdownMenuItem(value: h, child: Text(h)))
                      .toList(),
                  onChanged: (v) => setState(() => selectedHubungan = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);

                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (c) => const AlertDialog(content: CircularProgressIndicator()),
                );

                final success = await SupabaseService.updateOrangtua(
                  orangtuaId: orangtua['id'],
                  nama: namaController.text.trim(),
                  phone: phoneController.text.isNotEmpty ? phoneController.text.trim() : null,
                  address: addressController.text.isNotEmpty ? addressController.text.trim() : null,
                  pekerjaan: pekerjaanController.text.isNotEmpty ? pekerjaanController.text.trim() : null,
                  hubunganDenganSiswa: selectedHubungan,
                );

                if (mounted) {
                  Navigator.pop(context);

                  if (success) {
                    final orangtuaList = await SupabaseService.getOrangtua();
                    setState(() => _orangtuaList = orangtuaList);

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('✓ ${namaController.text} diperbarui'), backgroundColor: Colors.blue),
                    );
                  }
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteOrangtuaConfirmation(String orangtuaId, String orangtuaNama) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus Orangtua?'),
        content: Text('Yakin hapus $orangtuaNama?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(c);

              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (c) => const AlertDialog(content: CircularProgressIndicator()),
              );

              final success = await SupabaseService.deleteOrangtua(orangtuaId);

              if (mounted) {
                Navigator.pop(context);

                if (success) {
                  final orangtuaList = await SupabaseService.getOrangtua();
                  setState(() => _orangtuaList = orangtuaList);

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('✓ $orangtuaNama dihapus'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showOrangtuaSiswaDialog(String orangtuaId, String orangtuaNama) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Cari Siswa untuk $orangtuaNama'),
        content: SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: InputDecoration(
                  hintText: 'Cari siswa berdasarkan NISN atau nama...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (value) => setState(() {}),
              ),
              const SizedBox(height: 16),
              const Text(
                'Fitur untuk menghubungkan orangtua dengan siswa akan diimplementasikan di tahap berikutnya.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  // ==================== HELPER ====================

  Widget _buildEmptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(message, style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
        ],
      ),
    );
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(email);
  }

  List<DropdownMenuItem<String>> _generateTahunAjarOptions() {
    final now = DateTime.now();
    final currentYear = now.year;
    return List.generate(11, (i) {
      final year = currentYear - 5 + i;
      final tahunAjar = '$year/${year + 1}';
      return DropdownMenuItem(value: tahunAjar, child: Text(tahunAjar));
    });
  }

  // ==================== HELPER ====================

  Future<void> _loadSiswa() async {
    final siswa = await SupabaseService.getStudents();
    if (mounted) setState(() => _siswList = siswa);
  }
}
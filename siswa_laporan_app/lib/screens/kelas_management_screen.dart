import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/supabase_service.dart';
import '../models/user_model.dart';
import '../models/kelas_model.dart';
import '../providers/auth_provider.dart';

class KelasManagementScreen extends StatefulWidget {
  final String? tahunAjar;
  
  const KelasManagementScreen({Key? key, this.tahunAjar}) : super(key: key);

  @override
  State<KelasManagementScreen> createState() => _KelasManagementScreenState();
}

class _KelasManagementScreenState extends State<KelasManagementScreen> {
  List<Kelas> _kelasList = [];
  List<KelasTahun> _kelasTahunList = [];
  List<AppUser> _guruList = [];
  Map<String, List<String>> _waliGurusMap = {}; // Map: kelasTahunId -> List guru IDs
  Map<String, List<String>> _bkGurusMap = {}; // Map: kelasTahunId -> List guru IDs
  bool _isLoading = false;
  bool _showMigrationWarning = false;
  late String _currentTahunAjar;
  String _lastLoadedYear = '';
  late AuthProvider _authProvider;

  @override
  void initState() {
    super.initState();
    _authProvider = context.read<AuthProvider>();
    _initializeTahunAjar();
    
    // Listen to year changes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _authProvider.addListener(_onYearChanged);
    });
  }

  void _initializeTahunAjar() {
    if (widget.tahunAjar != null) {
      _currentTahunAjar = widget.tahunAjar!;
    } else {
      final authProvider = context.read<AuthProvider>();
      _currentTahunAjar = authProvider.currentTahunAjar;
    }
    _loadData();
  }

  void _onYearChanged() {
    final authProvider = context.read<AuthProvider>();
    final newYear = authProvider.currentTahunAjar;
    
    if (newYear != _lastLoadedYear) {
      print('🔔 [KelasManagement] Year changed! Old: $_lastLoadedYear, New: $newYear');
      setState(() {
        _currentTahunAjar = newYear;
      });
      _loadData();
    }
  }

  @override
  void dispose() {
    _authProvider.removeListener(_onYearChanged);
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _showMigrationWarning = false;
    });

    try {
      // Load kelas
      final kelas = await SupabaseService.getAllKelas();
      final guru = await SupabaseService.getGurus();
      
      // Load kelas tahun untuk tahun pelajaran saat ini SAJA
      final kelasTahun = await SupabaseService.getKelasTahunByYear(_currentTahunAjar);

      print('[KelasManagement._loadData] Loading for year: $_currentTahunAjar');
      print('   - Kelas: ${kelas.length}');
      print('   - Kelas Tahun: ${kelasTahun.length}');
      
      if (kelasTahun.isEmpty) {
        print('[KelasManagement._loadData] No kelas_tahun found! List is empty.');
        print('   → This might mean no assignments have been made yet for this year.');
      }

      // Clear maps untuk tahun yang baru
      final waliMap = <String, List<String>>{};
      final bkMap = <String, List<String>>{};
      
      // Load all guru assignments for THIS YEAR ONLY
      for (final kt in kelasTahun) {
        final waliGurus = await SupabaseService.getWaliGurusForKelas(kt.id);
        final bkGurus = await SupabaseService.getBKGurusForKelas(kt.id);
        
        waliMap[kt.id] = waliGurus.map((w) => w.guruId).toList();
        bkMap[kt.id] = bkGurus.map((b) => b.guruId).toList();
      }

      if (mounted) {
        setState(() {
          _kelasList = kelas;
          _guruList = guru.where((g) => g.role == 'guru').toList();
          _kelasTahunList = kelasTahun; // Hanya untuk tahun saat ini
          _waliGurusMap = waliMap;      // Fresh map untuk tahun saat ini
          _bkGurusMap = bkMap;          // Fresh map untuk tahun saat ini
          _lastLoadedYear = _currentTahunAjar; // Track tahun yang sudah di-load
          print('[KelasManagement._loadData] Data loaded for $_currentTahunAjar');
          print('   - Wali assignments: ${waliMap.length}');
          print('   - BK assignments: ${bkMap.length}');
          
          // Log detailed assignment info
          for (var entry in waliMap.entries) {
            print('   - Wali Kelas Tahun ${entry.key}: ${entry.value.length} guru(s)');
          }
          for (var entry in bkMap.entries) {
            print('   - BK Kelas Tahun ${entry.key}: ${entry.value.length} guru(s)');
          }
        });
      }

      // Cek schema ready
      if (kelas.isEmpty && _kelasList.isEmpty) {
        setState(() {
          _showMigrationWarning = true;
        });
      }
    } catch (e) {
      print('Error loading kelas data: $e');
      if (mounted) {
        setState(() {
          _showMigrationWarning = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showAddKelasDialog() {
    final namaController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tambah Kelas Baru'),
        content: TextField(
          controller: namaController,
          decoration: const InputDecoration(
            hintText: 'Nama Kelas (misal: X-A, XI-B)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (namaController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Nama kelas wajib diisi')),
                );
                return;
              }

              try {
                final kelas = await SupabaseService.createKelas(namaController.text.trim());
                if (mounted) {
                  Navigator.pop(context);
                  if (kelas != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('✓ Kelas berhasil ditambahkan')),
                    );
                    _loadData();
                  }
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  Future<void> _syncKelasFromStudents() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sinkronisasi Kelas'),
        content: const Text('Aplikasi akan memindai semua kelas dari data siswa dan membuat kelas baru yang belum ada.\n\nLanjutkan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _performSync();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
            ),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
  }

  Future<void> _performSync() async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🔄 Sedang sinkronisasi data...'),
          backgroundColor: Colors.blue,
        ),
      );

      final createdKelas = await SupabaseService.syncKelasFromStudents();

      if (mounted) {
        _loadData();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Sinkronisasi selesai! ${createdKelas.length} kelas baru dibuat.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error sinkronisasi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showEditKelasDialog(Kelas kelas) {
    final namaController = TextEditingController(text: kelas.namaKelas);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Kelas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: namaController,
              decoration: const InputDecoration(
                hintText: 'Nama Kelas',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Fitur Advanced (Tahun Ajar, Wali, BK):\nGunakan Supabase Console untuk setup manual.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showAssignGuruDialog(kelas);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
            ),
            child: const Text('Assign Guru Wali & BK'),
          ),
        ],
      ),
    );
  }

  void _showAssignGuruDialog(Kelas kelas) async {
    // Get or create kelas_tahun for current year
    KelasTahun? kelasTahun;
    List<String> selectedWali = [];
    List<String> selectedBK = [];
    bool isCreatingKelasTahun = false;

    try {
      kelasTahun = _kelasTahunList.firstWhere(
        (kt) => kt.kelasId == kelas.id && kt.tahunPelajaran == _currentTahunAjar,
      );
      // Get selected gurus from the maps
      selectedWali = List.from(_waliGurusMap[kelasTahun.id] ?? []);
      selectedBK = List.from(_bkGurusMap[kelasTahun.id] ?? []);
    } catch (e) {
      // Tidak ada kelas_tahun, akan di-create
      isCreatingKelasTahun = true;
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(
            'Assign Guru: ${kelas.namaKelas} (${ isCreatingKelasTahun ? "BARU" : ""})',
            style: const TextStyle(fontSize: 14),
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info tahun pelajaran
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Tahun: $_currentTahunAjar',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Guru Wali Section
                  const Text(
                    '👩‍🏫 Guru Wali (Bisa Multiple):',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 200),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.blue.shade200),
                      borderRadius: BorderRadius.circular(4),
                      color: Colors.blue.shade50,
                    ),
                    child: _guruList.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text(
                              'Belum ada guru',
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: _guruList.length,
                            itemBuilder: (context, index) {
                              final guru = _guruList[index];
                              final isWali = selectedWali.contains(guru.id);

                              return CheckboxListTile(
                                dense: true,
                                value: isWali,
                                onChanged: (value) {
                                  setState(() {
                                    if (value == true) {
                                      selectedWali.add(guru.id);
                                    } else {
                                      selectedWali.remove(guru.id);
                                    }
                                  });
                                },
                                title: Text(
                                  guru.nama,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                subtitle: Text(
                                  guru.email,
                                  style: const TextStyle(fontSize: 10),
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 16),

                  // Guru BK Section
                  const Text(
                    '💼 Guru BK (Bisa Multiple):',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Colors.purple,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 200),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.purple.shade200),
                      borderRadius: BorderRadius.circular(4),
                      color: Colors.purple.shade50,
                    ),
                    child: _guruList.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text(
                              'Belum ada guru',
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: _guruList.length,
                            itemBuilder: (context, index) {
                              final guru = _guruList[index];
                              final isBK = selectedBK.contains(guru.id);

                              return CheckboxListTile(
                                dense: true,
                                value: isBK,
                                onChanged: (value) {
                                  setState(() {
                                    if (value == true) {
                                      selectedBK.add(guru.id);
                                    } else {
                                      selectedBK.remove(guru.id);
                                    }
                                  });
                                },
                                title: Text(
                                  guru.nama,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                subtitle: Text(
                                  guru.email,
                                  style: const TextStyle(fontSize: 10),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  // Create kelas_tahun jika belum ada
                  KelasTahun? finalKelasTahun = kelasTahun;
                  
                  if (finalKelasTahun == null) {
                    finalKelasTahun = await SupabaseService.createKelasTahun(
                      kelas.id,
                      _currentTahunAjar,
                    );
                    
                    if (finalKelasTahun == null) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('❌ Gagal membuat kelas tahun'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                      return;
                    }
                  }

                  // Hapus existing assignments
                  final existingWali = await SupabaseService.getWaliGurusForKelas(
                    finalKelasTahun.id,
                  );
                  for (final w in existingWali) {
                    await SupabaseService.removeWaliGuruFromKelas(w.id);
                  }

                  final existingBK = await SupabaseService.getBKGurusForKelas(
                    finalKelasTahun.id,
                  );
                  for (final b in existingBK) {
                    await SupabaseService.removeBKGuruFromKelas(b.id);
                  }

                  // Add new wali assignments
                  for (final guruId in selectedWali) {
                    await SupabaseService.addWaliGuruToKelas(
                      finalKelasTahun.id,
                      guruId,
                    );
                  }

                  // Add new BK assignments
                  for (final guruId in selectedBK) {
                    await SupabaseService.addBKGuruToKelas(
                      finalKelasTahun.id,
                      guruId,
                    );
                  }

                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('✅ Guru berhasil di-assign!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                    _loadData();
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('❌ Error: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
              ),
              child: const Text('💾 Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteKelas(Kelas kelas) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Kelas'),
        content: Text('Yakin ingin menghapus kelas "${kelas.namaKelas}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                if (mounted) {
                  Navigator.pop(context);
                  
                  // Show loading
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Menghapus kelas...'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                  
                  // Delete kelas
                  final success = await SupabaseService.deleteKelas(kelas.id);
                  
                  if (mounted) {
                    if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('✅ Kelas berhasil dihapus')),
                      );
                      // Refresh data
                      await _loadData();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('❌ Gagal menghapus kelas')),
                      );
                    }
                  }
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('❌ Error: $e')),
                  );
                }
              }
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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_showMigrationWarning) ...[
          Container(
            color: Colors.amber.shade100,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '⚠️ Setup Database Diperlukan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Fitur Kelas Management memerlukan update database schema yang baru.\n\nLangkah:\n1. Buka Supabase Console\n2. SQL Editor\n3. Copy-paste schema dari lib/schema.sql bagian:\n   - TABLE KELAS\n   - TABLE KELAS_TAHUN\n   - TABLE KELAS_WALI\n   - TABLE KELAS_BK\n4. Jalankan query',
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _loadData,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Cek Ulang'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
        ],
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              ElevatedButton.icon(
                onPressed: _showAddKelasDialog,
                icon: const Icon(Icons.add),
                label: const Text('Tambah Kelas'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _syncKelasFromStudents,
                icon: const Icon(Icons.sync),
                label: const Text('Sinkronisasi dari Siswa'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade600,
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _kelasList.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.class_, size: 64, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text(
                            'Belum ada kelas',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _kelasList.length,
                      itemBuilder: (context, index) {
                        final kelas = _kelasList[index];
                        
                        // Get guru assignments untuk kelas ini
                        final kelasTahun = _kelasTahunList.firstWhere(
                          (kt) => kt.kelasId == kelas.id && kt.tahunPelajaran == _currentTahunAjar,
                          orElse: () => KelasTahun(
                            id: '',
                            kelasId: kelas.id,
                            tahunPelajaran: _currentTahunAjar,
                            createdAt: DateTime.now(),
                            updatedAt: DateTime.now(),
                          ),
                        );
                        
                        // Get guru IDs from maps
                        final waliIds = _waliGurusMap[kelasTahun.id] ?? [];
                        final bkIds = _bkGurusMap[kelasTahun.id] ?? [];
                        
                        final waliNames = waliIds.isNotEmpty
                            ? _guruList
                                .where((g) => waliIds.contains(g.id))
                                .map((g) => g.nama)
                                .join(', ')
                            : 'Belum dipilih';
                        
                        final bkNames = bkIds.isNotEmpty
                            ? _guruList
                                .where((g) => bkIds.contains(g.id))
                                .map((g) => g.nama)
                                .join(', ')
                            : 'Belum dipilih';
                        
                        return Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: ListTile(
                            onTap: () => _showAssignGuruDialog(kelas),
                            leading: CircleAvatar(
                              backgroundColor: Colors.blue,
                              child: Text(
                                kelas.namaKelas.isNotEmpty ? kelas.namaKelas[0] : '?',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(
                              kelas.namaKelas,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  'Dibuat: ${kelas.createdAt.day}/${kelas.createdAt.month}/${kelas.createdAt.year}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 4,
                                  children: [
                                    Chip(
                                      label: Text(
                                        '👩‍🏫 Wali: $waliNames',
                                        style: const TextStyle(fontSize: 11),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      backgroundColor: Colors.blue.shade100,
                                      padding: const EdgeInsets.all(4),
                                    ),
                                    Chip(
                                      label: Text(
                                        '💼 BK: $bkNames',
                                        style: const TextStyle(fontSize: 11),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      backgroundColor: Colors.purple.shade100,
                                      padding: const EdgeInsets.all(4),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            trailing: PopupMenuButton(
                              itemBuilder: (context) => [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: const Text('✏️ Edit Nama'),
                                  onTap: () => _showEditKelasDialog(kelas),
                                ),
                                PopupMenuItem(
                                  value: 'assign',
                                  child: const Text('👥 Assign Guru'),
                                  onTap: () => _showAssignGuruDialog(kelas),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: const Text('🗑️ Hapus'),
                                  onTap: () => _confirmDeleteKelas(kelas),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

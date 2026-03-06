import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/violation_provider.dart';
import '../providers/auth_provider.dart';
import '../services/supabase_service.dart';

class ViolationManagementScreen extends StatefulWidget {
  const ViolationManagementScreen({super.key});

  @override
  State<ViolationManagementScreen> createState() => _ViolationManagementScreenState();
}

class _ViolationManagementScreenState extends State<ViolationManagementScreen> {
  final dateFormat = DateFormat('dd MMM yyyy', 'id_ID');
  String _filterKelas = 'Semua';
  String _filterJenisPelanggaran = 'Semua';
  List<String> _allJenisPelanggaran = [];

  @override
  void initState() {
    super.initState();
    _loadFilterOptions();
  }

  Future<void> _loadFilterOptions() async {
    final violations = await SupabaseService.getViolations();
    final jenisList = violations
        .map((v) => v.jenisPerlanggaran)
        .toSet()
        .toList();
    jenisList.sort();
    
    setState(() {
      _allJenisPelanggaran = jenisList;
    });
  }

  @override
  Widget build(BuildContext context) {
    final violationProvider = context.watch<ViolationProvider>();
    
    // Get all violations with student info
    final aggregated = violationProvider.getAggregatedViolationsByStudent();
    List<Map<String, dynamic>> allViolations = [];
    
    for (var entry in aggregated.values) {
      allViolations.addAll((entry['violations'] as List)
          .map((v) => {
            ...v.toMap(),
            'id': v.id,
            'studentName': entry['nama'],
            'studentKelas': entry['kelas'],
            'studentTahun': entry['tahunPelajaran'],
            'studentNisn': entry['nisn'],
            'studentId': entry['studentId'],
          }));
    }

    // Apply filters
    if (_filterKelas != 'Semua') {
      allViolations = allViolations
          .where((v) => v['studentKelas'] == _filterKelas)
          .toList();
    }
    
    if (_filterJenisPelanggaran != 'Semua') {
      allViolations = allViolations
          .where((v) => v['jenis_pelanggaran'] == _filterJenisPelanggaran)
          .toList();
    }

    // Sort by date descending
    allViolations.sort((a, b) => 
      DateTime.parse(b['tanggal_pelanggaran'].toString())
        .compareTo(DateTime.parse(a['tanggal_pelanggaran'].toString())));

    final allKelas = aggregated.values
        .map((e) => e['kelas'] as String)
        .toSet()
        .toList();
    allKelas.sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Pelanggaran'),
        backgroundColor: Colors.blue.shade800,
        elevation: 2,
      ),
      body: Column(
        children: [
          // Filter section
          Container(
            color: Colors.blue.shade50,
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _filterKelas,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Filter Kelas',
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: 'Semua',
                            child: Text('Semua Kelas'),
                          ),
                          ...allKelas.map((kelas) => DropdownMenuItem(
                            value: kelas,
                            child: Text(kelas),
                          )),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _filterKelas = value ?? 'Semua';
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _filterJenisPelanggaran,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Filter Jenis',
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: 'Semua',
                            child: Text('Semua Jenis'),
                          ),
                          ..._allJenisPelanggaran.map((jenis) => DropdownMenuItem(
                            value: jenis,
                            child: Text(jenis, overflow: TextOverflow.ellipsis),
                          )),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _filterJenisPelanggaran = value ?? 'Semua';
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Violations list
          Expanded(
            child: allViolations.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 48,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Tidak ada pelanggaran',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: allViolations.length,
                    itemBuilder: (context, index) {
                      final violation = allViolations[index];
                      final tanggal = DateTime.parse(
                        violation['tanggal_pelanggaran'].toString(),
                      );

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header row
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          violation['studentName'] ?? '-',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          'NIS: ${violation['studentNisn'] ?? '-'}',
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade100,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      violation['studentKelas'] ?? '-',
                                      style: TextStyle(
                                        color: Colors.blue.shade700,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              // Violation details
                              Text(
                                violation['jenis_pelanggaran'] ?? '-',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                              if (violation['deskripsi'] != null &&
                                  (violation['deskripsi'] as String).isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    'Deskripsi: ${violation['deskripsi']}',
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 8),
                              // Bottom row with date, score, and actions
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          dateFormat.format(tanggal),
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 10,
                                          ),
                                        ),
                                        Text(
                                          'Tahun: ${violation['studentTahun'] ?? '-'}',
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.red.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        '+${violation['skor_pelanggaran']}',
                                        style: const TextStyle(
                                          color: Colors.red,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      color: Colors.red,
                                      iconSize: 20,
                                      onPressed: () =>
                                          _showDeleteConfirmation(context,
                                              violation['id'], violation),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, String violationId,
      Map<String, dynamic> violation) {
    final authProvider = context.read<AuthProvider>();
    final currentGuruId = authProvider.currentUser?.id ?? '';
    final userRole = authProvider.currentUser?.role ?? 'operator'; // Default to operator for deletion

    print('[ViolationManagementScreen] Delete confirmation:');
    print('   violationId: $violationId');
    print('   currentGuruId: \"$currentGuruId\"');
    print('   userRole: \"$userRole\"');
    print('   currentUser: ${authProvider.currentUser?.email}');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Pelanggaran'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Apakah Anda yakin ingin menghapus pelanggaran ini?',
                  style: const TextStyle(fontWeight: FontWeight.bold),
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
                      Text(
                        'Siswa: ${violation['studentName'] ?? '-'}',
                        style: const TextStyle(fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Jenis: ${violation['jenis_pelanggaran'] ?? '-'}',
                        style: const TextStyle(fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Skor: +${violation['skor_pelanggaran'] ?? 0}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '⚠️ Tindakan ini tidak dapat dibatalkan!',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '👤 Peran: $userRole',
                  style: TextStyle(
                    color: Colors.blue.shade700,
                    fontSize: 10,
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
              final violationProvider = context.read<ViolationProvider>();

              print('[ViolationManagementScreen] Attempting delete: violationId=$violationId, guruId=$currentGuruId, role=$userRole');

              final success = await violationProvider.deleteReport(
                violationId,
                currentGuruId,
                userRole,
              );

              if (mounted) {
                Navigator.pop(context);
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✓ Pelanggaran berhasil dihapus'),
                      backgroundColor: Colors.green,
                      duration: Duration(seconds: 2),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✗ Gagal menghapus pelanggaran'),
                      backgroundColor: Colors.red,
                      duration: Duration(seconds: 2),
                    ),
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
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/violation_provider.dart';
import '../constants/violation_types.dart';
import '../services/supabase_service.dart';

class DetailViolationScreen extends StatefulWidget {
  final String studentId;

  const DetailViolationScreen({
    super.key,
    required this.studentId,
  });

  @override
  State<DetailViolationScreen> createState() => _DetailViolationScreenState();
}

class _DetailViolationScreenState extends State<DetailViolationScreen> {
  bool _hasShownWarning = false;

  @override
  Widget build(BuildContext context) {
    final violationProvider = context.read<ViolationProvider>();
    final dateFormat = DateFormat('dd MMM yyyy', 'id_ID');

    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        violationProvider.getViolationsByStudentId(widget.studentId),
        violationProvider.getTotalScoreByStudentId(widget.studentId),
        SupabaseService.getStudentById(widget.studentId),
        // Get enhanced reports dengan data guru lengkap
        Future.value(violationProvider.getEnhancedReports()),
      ]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Detail Pelanggaran'),
              backgroundColor: Colors.blue.shade800,
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Detail Pelanggaran'),
              backgroundColor: Colors.blue.shade800,
            ),
            body: Center(child: Text('Error: ${snapshot.error}')),
          );
        }

        final violationsList = (snapshot.data?[0] as List?) ?? [];
        final totalScore = (snapshot.data?[1] as int?) ?? 0;
        final student = snapshot.data?[2];
        final enhancedReports = (snapshot.data?[3] as List<Map<String, dynamic>>?) ?? [];

        final studentName = student?.namaLengkap ?? 'Siswa';
        final consequenceCategory =
            ViolationScores.getConsequenceCategory(totalScore);

        // Check if score is high (>=50) and show warning
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (totalScore >= 50 && !_hasShownWarning) {
            _hasShownWarning = true;
            _showHighScoreWarning(
                context, studentName, totalScore, consequenceCategory);
          }
        });

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Pelanggaran'),
            backgroundColor: Colors.blue.shade800,
            elevation: 2,
          ),
          body: violationsList.isEmpty
              ? Center(
                  child: Text(
                    'Belum ada data pelanggaran untuk siswa ini',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Student Info Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 30,
                                backgroundColor: Colors.blue.shade700,
                                child: Text(
                                  studentName.isNotEmpty ? studentName[0].toUpperCase() : '?',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      studentName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    Text(
                                      'NIS: ${student?.nisn ?? '-'}',
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Kelas: ${student?.kelas ?? '-'}',
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 12,
                                      ),
                                    ),
                                    if (student?.tahunPelajaran != null)
                                      Text(
                                        'Tahun: ${student?.tahunPelajaran ?? '-'}',
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                          fontSize: 12,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _getScoreColor(totalScore).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _getScoreColor(totalScore),
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  totalScore.toString(),
                                  style: TextStyle(
                                    color: _getScoreColor(totalScore),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                                Text(
                                  consequenceCategory,
                                  style: TextStyle(
                                    color: _getScoreColor(totalScore),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Violations List
                  Text(
                    'Riwayat Pelanggaran (${violationsList.length})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: violationsList.length,
                    itemBuilder: (context, index) {
                      final violation = violationsList[index];
                      // Cari data dari enhanced reports dengan guru BK yang sudah lengkap
                      final report = enhancedReports.firstWhere(
                        (r) => r['violation_id'] == violation.id,
                        orElse: () => {},
                      );
                      final hasSomeTindakan = report.isNotEmpty && 
                          report['jenis_tindakan'] != null;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              violation.jenisPerlanggaran,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                              ),
                                            ),
                                            if (violation.deskripsi != null && violation.deskripsi!.isNotEmpty)
                                              Text(
                                                'Deskripsi: ${violation.deskripsi}',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey.shade600,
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
                                          color: Colors.red.withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          '+${violation.skorPerlanggaran}',
                                          style: const TextStyle(
                                            color: Colors.red,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        dateFormat.format(violation.tanggalPerlanggaran),
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                          fontSize: 10,
                                        ),
                                      ),
                                      // WhatsApp button untuk hubungi orang tua
                                      GestureDetector(
                                        onTap: (student?.noTeleponWali != null &&
                                                student!.noTeleponWali!.isNotEmpty)
                                            ? () => _openWhatsApp(
                                                  student!.noTeleponWali!,
                                                  student!.namaWali ?? 'Orang Tua',
                                                  student!.namaLengkap,
                                                  violation.jenisPerlanggaran,
                                                  violation.skorPerlanggaran,
                                                  violation.tanggalPerlanggaran,
                                                  violation.deskripsi,
                                                )
                                            : () => _showPhoneNumberWarning(context),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: (student?.noTeleponWali != null &&
                                                    student!.noTeleponWali!.isNotEmpty)
                                                ? const Color(0xFF25D366)
                                                : Colors.grey.shade400,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.chat_bubble,
                                                color: Colors.white,
                                                size: 16,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'WA',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // Action section untuk pelanggaran ini
                            if (hasSomeTindakan)
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: const BorderRadius.only(
                                    bottomLeft: Radius.circular(12),
                                    bottomRight: Radius.circular(12),
                                  ),
                                ),
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.check_circle,
                                          color: Colors.green.shade700,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Tindakan Sudah Dicatat',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green.shade700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.purple.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'GURU BK',
                                        style: TextStyle(
                                          color: Colors.purple,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Jenis Tindakan: ${report['jenis_tindakan']}',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    if (report['deskripsi'] != null && 
                                        (report['deskripsi'] as String).isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Deskripsi: ${report['deskripsi']}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 12),
                                    // Status laporan
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: (report['status'] == 'completed')
                                            ? Colors.green.shade100
                                            : Colors.orange.shade100,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: (report['status'] == 'completed')
                                              ? Colors.green.shade300
                                              : Colors.orange.shade300,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            (report['status'] == 'completed')
                                                ? Icons.check_circle
                                                : Icons.schedule,
                                            size: 16,
                                            color: (report['status'] == 'completed')
                                                ? Colors.green.shade700
                                                : Colors.orange.shade700,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Status: ${(report['status'] == 'completed') ? 'Selesai' : 'Pending'}',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: (report['status'] == 'completed')
                                                  ? Colors.green.shade700
                                                  : Colors.orange.shade700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius: const BorderRadius.only(
                                    bottomLeft: Radius.circular(12),
                                    bottomRight: Radius.circular(12),
                                  ),
                                ),
                                padding: const EdgeInsets.all(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (report['status'] == 'completed')
                                        ? Colors.green.shade100
                                        : Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: (report['status'] == 'completed')
                                          ? Colors.green.shade300
                                          : Colors.orange.shade300,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        (report['status'] == 'completed')
                                            ? Icons.check_circle
                                            : Icons.schedule,
                                        size: 20,
                                        color: (report['status'] == 'completed')
                                            ? Colors.green.shade700
                                            : Colors.orange.shade700,
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'Status: ${(report['status'] == 'completed') ? 'Selesai' : 'Pending'}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: (report['status'] == 'completed')
                                              ? Colors.green.shade700
                                              : Colors.orange.shade700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
      },
    );
  }

  Color _getScoreColor(int score) {
    if (score >= 100) {
      return Colors.red;
    } else if (score >= 41) {
      return Colors.orange;
    } else {
      return Colors.green;
    }
  }

  Future<void> _openWhatsApp(
    String phoneNumber,
    String parentName,
    String studentName,
    String violationType,
    int violationScore,
    DateTime violationDate,
    String? violationDescription,
  ) async {
    // Bersihkan nomor telepon (hapus karakter khusus)
    String cleanPhone = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');

    // Jika nomor mulai dengan 0, ganti dengan +62
    if (cleanPhone.startsWith('0')) {
      cleanPhone = '+62${cleanPhone.substring(1)}';
    } else if (!cleanPhone.startsWith('+')) {
      cleanPhone = '+$cleanPhone';
    }

    try {
      final dateFormat = DateFormat('dd MMMM yyyy', 'id_ID');
      final formattedDate = dateFormat.format(violationDate);

      // Buat pesan yang detail dan personal
      final message = '''Assalamu'alaikum $parentName,

Saya dengan hormat ingin memberitahukan tentang pelanggaran yang dilakukan oleh anak Anda:

📋 **Data Siswa:**
• Nama Anak: $studentName
• Tanggal Pelanggaran: $formattedDate

⚠️ **Detail Pelanggaran:**
• Jenis Pelanggaran: $violationType
• Skor Pelanggaran: $violationScore poin${violationDescription != null && violationDescription!.isNotEmpty ? '\n• Keterangan: $violationDescription' : ''}

🙏 **Permintaan:**
Mohon berkenan untuk menindak lanjuti hal ini di rumah dan memberikan bimbingan kepada anak Anda agar tidak mengulangi pelanggaran serupa.

Terima kasih atas perhatian dan kerjasama Anda.

Hormat,
Sekolah''';

      // Try multiple WhatsApp URL schemes
      final List<String> whatsappUrls = [
        'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}', // Web API
        'whatsapp://send?phone=$cleanPhone&text=${Uri.encodeComponent(message)}', // Android
        'whatsapp://send?phone=$cleanPhone', // Fallback Android
      ];

      bool urlLaunched = false;

      for (String url in whatsappUrls) {
        try {
          if (await canLaunchUrl(Uri.parse(url))) {
            await launchUrl(
              Uri.parse(url),
              mode: LaunchMode.externalApplication,
            );
            urlLaunched = true;
            break;
          }
        } catch (e) {
          print('⚠️ URL scheme $url gagal: $e');
          continue;
        }
      }

      if (!urlLaunched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('WhatsApp tidak terinstall atau tidak bisa dibuka. Pastikan WhatsApp Business/Personal terinstall di perangkat Anda.'),
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      print('❌ Error opening WhatsApp: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error membuka WhatsApp: $e')),
        );
      }
    }
  }

  void _showPhoneNumberWarning(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Nomor telepon wali belum diisi. Isi nomor telepon di menu Edit Siswa terlebih dahulu.'),
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _showHighScoreWarning(
    BuildContext context,
    String studentName,
    int totalScore,
    String category,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ Perhatian'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Siswa $studentName memiliki skor pelanggaran yang TINGGI!',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _getScoreColor(totalScore).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Text(
                    'Total Skor: $totalScore',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _getScoreColor(totalScore),
                    ),
                  ),
                  Text(
                    'Kategori: $category',
                    style: TextStyle(
                      fontSize: 12,
                      color: _getScoreColor(totalScore),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Perlu segera ditindaklanjuti oleh Guru Ketertiban atau BK.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}

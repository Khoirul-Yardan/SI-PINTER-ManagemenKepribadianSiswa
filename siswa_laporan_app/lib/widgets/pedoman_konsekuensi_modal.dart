import 'package:flutter/material.dart';
import '../constants/violation_types.dart';

class PedomanConsekuensiModal extends StatelessWidget {
  const PedomanConsekuensiModal({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pedoman Konsekuensi',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Pemberian Konsekuensi Berdasarkan Skor Pelanggaran',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              _buildConsequenceCard(
                context,
                'RINGAN',
                Colors.green,
                'Skor: 05 - 40',
                _getActions('Ringan'),
              ),
              const SizedBox(height: 12),
              _buildConsequenceCard(
                context,
                'SEDANG',
                Colors.orange,
                'Skor: 41 - 99',
                _getActions('Sedang'),
              ),
              const SizedBox(height: 12),
              _buildConsequenceCard(
                context,
                'BERAT',
                Colors.red,
                'Skor: 100+',
                _getActions('Berat'),
              ),
              const SizedBox(height: 20),
              Text(
                'Catatan Penting',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: const Text(
                  '• Skor pelanggaran bersifat akumulatif\n'
                  '• Setiap pelanggaran dicatat secara independen dengan tindakannya sendiri\n'
                  '• Hanya Guru BK dan Guru Ketertiban yang boleh mencatat tindakan\n'
                  '• Tindakan bisa disesuaikan menurut pedoman dan kondisi siswa',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConsequenceCard(
    BuildContext context,
    String title,
    Color color,
    String scoreRange,
    List<String> actions,
  ) {
    return Card(
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: color, width: 4),
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  scoreRange,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...actions
                .map(
                  (action) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            action,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ],
        ),
      ),
    );
  }

  /// Mengambil daftar tindakan dari kategori pelanggaran dengan null safety
  List<String> _getActions(String category) {
    try {
      final categoryData = ViolationScores.consequenceCategories[category];
      if (categoryData == null) {
        return ['Data tidak tersedia'];
      }
      
      final actions = categoryData['tindakan'];
      if (actions is! List<String>) {
        return ['Format data tidak sesuai'];
      }
      
      return actions;
    } catch (e) {
      return ['Terjadi kesalahan saat mengambil data'];
    }
  }}
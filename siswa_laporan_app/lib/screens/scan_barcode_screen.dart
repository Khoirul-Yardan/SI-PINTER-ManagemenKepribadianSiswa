import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'dart:io' show Platform;

class ScanBarcodeScreen extends StatefulWidget {
  const ScanBarcodeScreen({super.key});

  @override
  State<ScanBarcodeScreen> createState() => _ScanBarcodeScreenState();
}

class _ScanBarcodeScreenState extends State<ScanBarcodeScreen> {
  late MobileScannerController _cameraController;
  bool _isScanning = true;
  late TextEditingController _nisManualController;

  @override
  void initState() {
    super.initState();
    _nisManualController = TextEditingController();
    _cameraController = MobileScannerController(
      facing: CameraFacing.back,
      returnImage: false,
      detectionTimeoutMs: 1000,
    );
    
    // Check platform support
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isSupportedPlatform()) {
        _showPlatformNotSupportedDialog();
      }
    });
  }
  
  @override
  void dispose() {
    _nisManualController.dispose();
    _cameraController.dispose();
    super.dispose();
  }
  
  bool _isSupportedPlatform() {
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (e) {
      // Web platform doesn't support Platform checks
      return false;
    }
  }
  
  void _showPlatformNotSupportedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Platform Tidak Didukung'),
        content: const Text(
          'Fitur scan barcode hanya tersedia di perangkat Android atau iOS.\n\n'
          'Silakan gunakan input manual NIS.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showManualNisDialog();
            },
            child: const Text('Input Manual NIS'),
          ),
        ],
      ),
    );
  }

  void _handleBarcode(BarcodeCapture barcode) {

    final List<Barcode> barcodes = barcode.barcodes;
    for (final bc in barcodes) {
      final rawValue = bc.rawValue;
      if (rawValue != null && rawValue.isNotEmpty) {
        print('✅ [ScanBarcodeScreen] Barcode scanned: $rawValue');
        setState(() {
          _isScanning = false;
        });

        // Pass NIS to InputViolationScreen
        Navigator.of(context).pushReplacementNamed(
          '/input-violation',
          arguments: {'nisPreFilled': rawValue},
        );
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Barcode NIS'),
        backgroundColor: Colors.blue.shade700,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'Batal',
          ),
        ],
      ),
      body: !_isSupportedPlatform()
          ? _buildManualInputFallback()
          : Stack(
        children: [
          // Camera Scanner
          MobileScanner(
            controller: _cameraController,
            onDetect: _handleBarcode,
            errorBuilder: (context, error) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 64, color: Colors.red.shade400),
                    const SizedBox(height: 16),
                    Text(
                      'Gagal membuka kamera',
                      style: TextStyle(color: Colors.red.shade400, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Text(error.errorCode.toString(), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Kembali'),
                    ),
                  ],
                ),
              );
            },
            placeholderBuilder: (context) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text('Menginisialisasi kamera...', style: TextStyle(color: Colors.grey.shade600)),
                  ],
                ),
              );
            },
          ),

          // Overlay with scanning guide
          Positioned.fill(
            child: Column(
              children: [
                Expanded(
                  flex: 1,
                  child: Container(
                    color: Colors.black.withOpacity(0.5),
                  ),
                ),
                SizedBox(
                  height: 250,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _ScannerOverlayPainter(),
                        ),
                      ),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 280,
                            height: 180,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Colors.green.shade400,
                                width: 3,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Container(
                    color: Colors.black.withOpacity(0.5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Arahkan barcode ke dalam frame',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close),
                          label: const Text('Batal'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade600,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Torch toggle button
          Positioned(
            bottom: 24,
            right: 24,
            child: FloatingActionButton(
              mini: true,
              backgroundColor: Colors.blue.shade700,
              onPressed: () {
                _cameraController.toggleTorch();
              },
              child: const Icon(Icons.flashlight_on),
            ),
          ),

          // Manual NIS input option
          Positioned(
            bottom: 24,
            left: 24,
            child: FloatingActionButton(
              mini: true,
              backgroundColor: Colors.amber.shade600,
              onPressed: () => _showManualNisDialog(),
              child: const Icon(Icons.keyboard, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManualInputFallback() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.amber.shade200, width: 2),
              ),
              child: Column(
                children: [
                  Icon(Icons.info_outline, size: 48, color: Colors.amber.shade700),
                  const SizedBox(height: 16),
                  Text(
                    'Platform Tidak Mendukung Scan',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.amber.shade900,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Fitur scan barcode hanya tersedia di Android dan iOS.\n\n'
                    'Silakan gunakan input manual NIS di bawah ini.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.amber.shade800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _nisManualController,
                    decoration: InputDecoration(
                      labelText: 'NIS Siswa',
                      hintText: 'Masukkan nomor induk siswa',
                      prefixIcon: const Icon(Icons.numbers),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      if (_nisManualController.text.isNotEmpty) {
                        Navigator.of(context).pushReplacementNamed(
                          '/input-violation',
                          arguments: {'nisPreFilled': _nisManualController.text},
                        );
                      }
                    },
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Lanjut'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      backgroundColor: Colors.blue.shade700,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showManualNisDialog() {
    final nisController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Input NIS Manual'),
        content: TextField(
          controller: nisController,
          decoration: const InputDecoration(
            labelText: 'NIS Siswa',
            hintText: 'Masukkan nomor induk siswa',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.numbers),
          ),
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final nis = nisController.text.trim();
              if (nis.isNotEmpty) {
                Navigator.pop(context);
                Navigator.of(context).pushReplacementNamed(
                  '/input-violation',
                  arguments: {'nisPreFilled': nis},
                );
              }
            },
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.green.shade400
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    // Animated lines
    const double cornerSize = 20;
    const double squareSize = 280;
    const double squareMarginTop = 35;

    final double startX = (size.width - squareSize) / 2;
    final double startY = squareMarginTop + (250 - squareSize) / 2;

    // Top-left corner
    canvas.drawLine(Offset(startX, startY), Offset(startX + cornerSize, startY), paint);
    canvas.drawLine(Offset(startX, startY), Offset(startX, startY + cornerSize), paint);

    // Top-right corner
    canvas.drawLine(Offset(startX + squareSize, startY), Offset(startX + squareSize - cornerSize, startY), paint);
    canvas.drawLine(Offset(startX + squareSize, startY), Offset(startX + squareSize, startY + cornerSize), paint);

    // Bottom-left corner
    canvas.drawLine(Offset(startX, startY + squareSize), Offset(startX + cornerSize, startY + squareSize), paint);
    canvas.drawLine(Offset(startX, startY + squareSize), Offset(startX, startY + squareSize - cornerSize), paint);

    // Bottom-right corner
    canvas.drawLine(Offset(startX + squareSize, startY + squareSize), Offset(startX + squareSize - cornerSize, startY + squareSize), paint);
    canvas.drawLine(Offset(startX + squareSize, startY + squareSize), Offset(startX + squareSize, startY + squareSize - cornerSize), paint);
  }

  @override
  bool shouldRepaint(_ScannerOverlayPainter oldDelegate) => false;
}

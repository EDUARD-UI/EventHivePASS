import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../core/theme/app_theme.dart';
import '../models/checkin_models.dart';
import '../services/api_service.dart';
import '../widgets/app_toast.dart';
import '../widgets/checkin_modal.dart';
import 'login_screen.dart';

class ScannerScreen extends StatefulWidget {
  final String userEmail;
  final String userRole;

  const ScannerScreen({
    super.key,
    required this.userEmail,
    required this.userRole,
  });

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> with SingleTickerProviderStateMixin {
  late final MobileScannerController _scannerController;
  late final AnimationController _scanLineAnimController;

  bool _isProcessingScan = false;
  bool _isTorchOn = false;

  // Session stats
  int _validCount = 0;
  int _rejectedCount = 0;
  final List<CheckinResult> _scanHistory = [];

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );

    _scanLineAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _scanLineAnimController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _handleBarcodeDetected(BarcodeCapture capture) async {
    if (_isProcessingScan) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final String? rawValue = barcodes.first.rawValue;
    if (rawValue == null || rawValue.trim().isEmpty) return;

    await _processTicketCode(rawValue.trim());
  }

  Future<void> _processTicketCode(String code) async {
    if (_isProcessingScan) return;

    setState(() => _isProcessingScan = true);
    HapticFeedback.mediumImpact();

    try {
      final result = await ApiService.checkin(code);

      // Actualizar estadísticas de la sesión
      setState(() {
        if (result.isSuccess) {
          _validCount++;
        } else {
          _rejectedCount++;
        }
        _scanHistory.insert(0, result);
        if (_scanHistory.length > 50) _scanHistory.removeLast();
      });

      // Feedback háptico según resultado
      if (result.isSuccess) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.vibrate();
      }

      if (!mounted) return;

      // Mostrar alerta modal interactiva de validación
      await CheckinModal.show(
        context,
        result: result,
        onDismiss: () {
          // Reanudar escaneo al cerrar
          if (mounted) {
            setState(() => _isProcessingScan = false);
          }
        },
      );
    } catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        message: 'Error al procesar: $e',
        type: ToastType.error,
      );
      setState(() => _isProcessingScan = false);
    }
  }

  Future<void> _toggleTorch() async {
    try {
      await _scannerController.toggleTorch();
      if (!mounted) return;
      setState(() {
        _isTorchOn = !_isTorchOn;
      });
      AppToast.show(
        context,
        message: _isTorchOn ? 'Linterna encendida' : 'Linterna apagada',
        type: ToastType.info,
        duration: const Duration(seconds: 1),
      );
    } catch (_) {
      if (!mounted) return;
      AppToast.show(
        context,
        message: 'No se pudo cambiar la linterna',
        type: ToastType.warning,
      );
    }
  }

  Future<void> _switchCamera() async {
    try {
      await _scannerController.switchCamera();
    } catch (_) {}
  }

  void _showManualEntryDialog() {
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Ingreso Manual de Código',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ingresa el código alfanumérico del boleto tal como aparece en el comprobante.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: textController,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: AppColors.primaryLight,
              ),
              decoration: const InputDecoration(
                hintText: 'Ej. BOL-001-ABC',
                prefixIcon: Icon(Icons.pin_rounded, color: AppColors.primary),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              final code = textController.text.trim();
              Navigator.of(ctx).pop();
              if (code.isNotEmpty) {
                _processTicketCode(code);
              }
            },
            child: const Text('Validar'),
          ),
        ],
      ),
    );
  }

  void _showHistoryBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, scrollController) {
            final timeFormat = DateFormat('hh:mm:ss a');
            return Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderLight,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Historial de Escaneos',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_scanHistory.length} registros',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: AppColors.border),
                Expanded(
                  child: _scanHistory.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.history_rounded,
                                size: 54,
                                color: AppColors.textMuted,
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Aún no has escaneado ningún boleto',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          itemCount: _scanHistory.length,
                          separatorBuilder: (context, index) =>
                              const Divider(color: AppColors.border, height: 1),
                          itemBuilder: (context, index) {
                            final item = _scanHistory[index];
                            final isSuccess = item.isSuccess;
                            final isAlreadyUsed = item.isAlreadyUsed;

                            final color = isSuccess
                                ? AppColors.success
                                : isAlreadyUsed
                                    ? AppColors.warning
                                    : AppColors.error;

                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: color.withValues(alpha: 0.15),
                                child: Icon(
                                  isSuccess
                                      ? Icons.check_circle_rounded
                                      : isAlreadyUsed
                                          ? Icons.history_rounded
                                          : Icons.cancel_rounded,
                                  color: color,
                                  size: 22,
                                ),
                              ),
                              title: Text(
                                item.qrCode,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                item.message,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: color,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              trailing: Text(
                                timeFormat.format(item.timestamp),
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('¿Cerrar Sesión?'),
        content: const Text(
          'Tendrás que volver a ingresar tus credenciales para escanear boletos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Cerrar Sesión', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ApiService.logout();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final scanBoxSize = (size.width * 0.72).clamp(220.0, 320.0);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera scanner preview
          Positioned.fill(
            child: MobileScanner(
              controller: _scannerController,
              onDetect: _handleBarcodeDetected,
            ),
          ),

          // Custom darkened overlay with transparent center window
          Positioned.fill(
            child: CustomPaint(
              painter: _ScannerOverlayPainter(
                boxSize: scanBoxSize,
                borderRadius: 24,
                borderColor: AppColors.primary,
              ),
            ),
          ),

          // Animated scanning laser line inside the center window
          Center(
            child: SizedBox(
              width: scanBoxSize,
              height: scanBoxSize,
              child: AnimatedBuilder(
                animation: _scanLineAnimController,
                builder: (context, child) {
                  return CustomPaint(
                    painter: _LaserScanLinePainter(
                      progress: _scanLineAnimController.value,
                      color: AppColors.primaryLight,
                    ),
                  );
                },
              ),
            ),
          ),

          // Top Header Bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.85),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    // App Logo & Titles
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.5)),
                      ),
                      padding: const EdgeInsets.all(6),
                      child: Image.asset(
                        'assets/images/logo.png',
                        errorBuilder: (context, error, stackTrace) => const Icon(
                          Icons.confirmation_number_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Eventhive',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const Text(
                                'PASS',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: AppColors.primary.withValues(alpha: 0.4),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  widget.userRole.isNotEmpty ? widget.userRole : 'OPERADOR',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryLight,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            widget.userEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Torch toggle
                    IconButton(
                      icon: Icon(
                        _isTorchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                        color: _isTorchOn ? AppColors.primary : Colors.white70,
                      ),
                      onPressed: _toggleTorch,
                    ),

                    // Switch camera
                    IconButton(
                      icon: const Icon(
                        Icons.flip_camera_ios_rounded,
                        color: Colors.white70,
                      ),
                      onPressed: _switchCamera,
                    ),

                    // Logout
                    IconButton(
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: Colors.white70,
                      ),
                      onPressed: _handleLogout,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Central Instructions
          Positioned(
            top: (size.height / 2) + (scanBoxSize / 2) + 20,
            left: 20,
            right: 20,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isProcessingScan)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(AppColors.primary),
                          ),
                        )
                      else
                        const Icon(
                          Icons.qr_code_scanner_rounded,
                          color: AppColors.primary,
                          size: 16,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        _isProcessingScan
                            ? 'Verificando con EventHive...'
                            : 'Alinea el código QR dentro del marco',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Bottom Action Panel with stats
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.95),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                border: const Border(top: BorderSide(color: AppColors.border)),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black45,
                    blurRadius: 20,
                    offset: Offset(0, -5),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Stats Counters Row
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            label: 'VÁLIDOS',
                            count: _validCount,
                            color: AppColors.success,
                            icon: Icons.check_circle_outline_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            label: 'RECHAZADOS',
                            count: _rejectedCount,
                            color: AppColors.error,
                            icon: Icons.cancel_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Quick Action Buttons
                    Row(
                      children: [
                        // Manual Entry Button
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _showManualEntryDialog,
                            icon: const Icon(Icons.keyboard_rounded, size: 18),
                            label: const Text('Código Manual'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textPrimary,
                              side: const BorderSide(color: AppColors.border),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // History Button
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _showHistoryBottomSheet,
                            icon: const Icon(Icons.history_rounded, size: 18),
                            label: const Text('Historial'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.surfaceElevated,
                              foregroundColor: AppColors.textPrimary,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: const BorderSide(color: AppColors.border),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required int count,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Custom Painter for the Camera Cutout Overlay
class _ScannerOverlayPainter extends CustomPainter {
  final double boxSize;
  final double borderRadius;
  final Color borderColor;

  _ScannerOverlayPainter({
    required this.boxSize,
    required this.borderRadius,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.65)
      ..style = PaintingStyle.fill;

    final center = Offset(size.width / 2, size.height / 2);
    final scanRect = Rect.fromCenter(
      center: center,
      width: boxSize,
      height: boxSize,
    );

    // Full screen path minus the central scanning window
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(scanRect, Radius.circular(borderRadius)))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, backgroundPaint);

    // Border around scanning window
    final borderPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawRRect(
      RRect.fromRectAndRadius(scanRect, Radius.circular(borderRadius)),
      borderPaint,
    );

    // Stylish Golden Corner Markers
    final cornerPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    const cornerLen = 28.0;

    // Top-Left
    canvas.drawLine(
      Offset(scanRect.left, scanRect.top + cornerLen),
      Offset(scanRect.left, scanRect.top + borderRadius),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(scanRect.left + borderRadius, scanRect.top),
      Offset(scanRect.left + cornerLen, scanRect.top),
      cornerPaint,
    );

    // Top-Right
    canvas.drawLine(
      Offset(scanRect.right, scanRect.top + cornerLen),
      Offset(scanRect.right, scanRect.top + borderRadius),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(scanRect.right - borderRadius, scanRect.top),
      Offset(scanRect.right - cornerLen, scanRect.top),
      cornerPaint,
    );

    // Bottom-Left
    canvas.drawLine(
      Offset(scanRect.left, scanRect.bottom - cornerLen),
      Offset(scanRect.left, scanRect.bottom - borderRadius),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(scanRect.left + borderRadius, scanRect.bottom),
      Offset(scanRect.left + cornerLen, scanRect.bottom),
      cornerPaint,
    );

    // Bottom-Right
    canvas.drawLine(
      Offset(scanRect.right, scanRect.bottom - cornerLen),
      Offset(scanRect.right, scanRect.bottom - borderRadius),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(scanRect.right - borderRadius, scanRect.bottom),
      Offset(scanRect.right - cornerLen, scanRect.bottom),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerOverlayPainter oldDelegate) {
    return oldDelegate.boxSize != boxSize || oldDelegate.borderColor != borderColor;
  }
}

// Laser scanline painter
class _LaserScanLinePainter extends CustomPainter {
  final double progress;
  final Color color;

  _LaserScanLinePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * progress;

    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          color.withValues(alpha: 0.8),
          color,
          color.withValues(alpha: 0.8),
          Colors.transparent,
        ],
        stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
      ).createShader(Rect.fromLTWH(0, y, size.width, 3))
      ..strokeWidth = 3;

    canvas.drawLine(Offset(10, y), Offset(size.width - 10, y), paint);
  }

  @override
  bool shouldRepaint(covariant _LaserScanLinePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

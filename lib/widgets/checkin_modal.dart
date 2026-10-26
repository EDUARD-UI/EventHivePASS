import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../models/checkin_models.dart';

class CheckinModal extends StatefulWidget {
  final CheckinResult result;
  final VoidCallback onDismiss;

  const CheckinModal({
    super.key,
    required this.result,
    required this.onDismiss,
  });

  static Future<void> show(
    BuildContext context, {
    required CheckinResult result,
    required VoidCallback onDismiss,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'CheckinModal',
      barrierColor: Colors.black.withValues(alpha: 0.75),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (ctx, anim1, anim2) {
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              Navigator.of(ctx).pop();
              onDismiss();
            }
          },
          child: CheckinModal(
            result: result,
            onDismiss: () {
              Navigator.of(ctx).pop();
              onDismiss();
            },
          ),
        );
      },
      transitionBuilder: (ctx, anim1, anim2, child) {
        final curveValue = Curves.easeOutBack.transform(anim1.value);
        return Transform.scale(
          scale: curveValue,
          child: Opacity(
            opacity: anim1.value.clamp(0.0, 1.0),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<CheckinModal> createState() => _CheckinModalState();
}

class _CheckinModalState extends State<CheckinModal> with SingleTickerProviderStateMixin {
  late final AnimationController _iconAnimController;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _iconAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _iconAnimController, curve: Curves.elasticOut),
    );
    _iconAnimController.forward();
  }

  @override
  void dispose() {
    _iconAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final bool isSuccess = result.isSuccess;
    final bool isAlreadyUsed = result.isAlreadyUsed;

    // SweetAlert2 status colors
    final Color mainColor = isSuccess
        ? const Color(0xFF10B981) // SweetAlert Green
        : isAlreadyUsed
            ? const Color(0xFFF59E0B) // SweetAlert Amber
            : const Color(0xFFEF4444); // SweetAlert Red

    final IconData icon = isSuccess
        ? Icons.check_rounded
        : isAlreadyUsed
            ? Icons.priority_high_rounded
            : Icons.close_rounded;

    final String title = isSuccess
        ? '¡Acceso Permitido!'
        : isAlreadyUsed
            ? '¡Boleto ya Registrado!'
            : '¡Acceso Denegado!';

    final fullDateFormat = DateFormat('dd/MM/yyyy • hh:mm:ss a');
    final screenHeight = MediaQuery.of(context).size.height;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 390),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: mainColor.withValues(alpha: 0.4),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.6),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: mainColor.withValues(alpha: 0.18),
                blurRadius: 28,
                spreadRadius: 2,
              ),
            ],
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: screenHeight * 0.85),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
              // SweetAlert2 Circular Icon with Elastic Animation
              ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: mainColor.withValues(alpha: 0.12),
                    border: Border.all(
                      color: mainColor,
                      width: 3.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: mainColor.withValues(alpha: 0.3),
                        blurRadius: 22,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      icon,
                      color: mainColor,
                      size: 50,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Title
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),

              // Server message
              Text(
                result.message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 20),

              // Ticket Details Card (Localidad y Fecha de escaneo - NUNCA mostrar código QR)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    // Localidad
                    _buildDetailRow(
                      icon: Icons.place_rounded,
                      label: 'LOCALIDAD',
                      value: result.localidad != null && result.localidad!.isNotEmpty
                          ? result.localidad!
                          : 'General',
                      highlightColor: AppColors.primaryLight,
                    ),
                    const Divider(color: AppColors.border, height: 16),

                    // Fecha y hora de escaneo
                    _buildDetailRow(
                      icon: Icons.calendar_today_rounded,
                      label: 'FECHA ESCANEADO',
                      value: fullDateFormat.format(result.timestamp),
                    ),

                    // Evento (si viene disponible)
                    if (result.evento != null && result.evento!.isNotEmpty) ...[
                      const Divider(color: AppColors.border, height: 16),
                      _buildDetailRow(
                        icon: Icons.event_seat_rounded,
                        label: 'EVENTO',
                        value: result.evento!,
                      ),
                    ],

                    // Titular (si viene disponible)
                    if (result.nombreComprador != null && result.nombreComprador!.isNotEmpty) ...[
                      const Divider(color: AppColors.border, height: 16),
                      _buildDetailRow(
                        icon: Icons.person_rounded,
                        label: 'TITULAR',
                        value: result.nombreComprador!,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // SweetAlert2 Confirmation Action Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: widget.onDismiss,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: mainColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.qr_code_scanner_rounded, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Escanear Siguiente',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    Color? highlightColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: highlightColor ?? AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

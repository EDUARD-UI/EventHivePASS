import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

enum SweetAlertType {
  success,
  error,
  warning,
  info,
  question,
}

class SweetAlert extends StatefulWidget {
  final SweetAlertType type;
  final String title;
  final String? message;
  final Widget? contentWidget;
  final String confirmBtnText;
  final String? cancelBtnText;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;
  final Color? confirmBtnColor;

  const SweetAlert({
    super.key,
    required this.type,
    required this.title,
    this.message,
    this.contentWidget,
    this.confirmBtnText = 'Aceptar',
    this.cancelBtnText,
    this.onConfirm,
    this.onCancel,
    this.confirmBtnColor,
  });

  /// Muestra una alerta estilo SweetAlert2 animada
  static Future<bool?> show(
    BuildContext context, {
    required SweetAlertType type,
    required String title,
    String? message,
    Widget? contentWidget,
    String confirmBtnText = 'Aceptar',
    String? cancelBtnText,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
    Color? confirmBtnColor,
    bool barrierDismissible = true,
  }) {
    return showGeneralDialog<bool>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: 'SweetAlert',
      barrierColor: Colors.black.withValues(alpha: 0.72),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (ctx, anim1, anim2) {
        return PopScope(
          canPop: barrierDismissible,
          child: SweetAlert(
            type: type,
            title: title,
            message: message,
            contentWidget: contentWidget,
            confirmBtnText: confirmBtnText,
            cancelBtnText: cancelBtnText,
            onConfirm: () {
              Navigator.of(ctx).pop(true);
              onConfirm?.call();
            },
            onCancel: () {
              Navigator.of(ctx).pop(false);
              onCancel?.call();
            },
            confirmBtnColor: confirmBtnColor,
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

  /// Atajo para Alerta de Éxito
  static Future<bool?> showSuccess(
    BuildContext context, {
    required String title,
    String? message,
    String confirmBtnText = 'Entendido',
    VoidCallback? onConfirm,
  }) {
    return show(
      context,
      type: SweetAlertType.success,
      title: title,
      message: message,
      confirmBtnText: confirmBtnText,
      onConfirm: onConfirm,
    );
  }

  /// Atajo para Alerta de Error
  static Future<bool?> showError(
    BuildContext context, {
    required String title,
    String? message,
    String confirmBtnText = 'Entendido',
    VoidCallback? onConfirm,
  }) {
    return show(
      context,
      type: SweetAlertType.error,
      title: title,
      message: message,
      confirmBtnText: confirmBtnText,
      onConfirm: onConfirm,
    );
  }

  /// Atajo para Alerta de Advertencia
  static Future<bool?> showWarning(
    BuildContext context, {
    required String title,
    String? message,
    String confirmBtnText = 'Aceptar',
    VoidCallback? onConfirm,
  }) {
    return show(
      context,
      type: SweetAlertType.warning,
      title: title,
      message: message,
      confirmBtnText: confirmBtnText,
      onConfirm: onConfirm,
    );
  }

  /// Atajo para Confirmación estilo SweetAlert2 (con botón Aceptar y Cancelar)
  static Future<bool?> showConfirm(
    BuildContext context, {
    required String title,
    String? message,
    String confirmBtnText = 'Sí, continuar',
    String cancelBtnText = 'Cancelar',
    Color? confirmBtnColor,
  }) {
    return show(
      context,
      type: SweetAlertType.question,
      title: title,
      message: message,
      confirmBtnText: confirmBtnText,
      cancelBtnText: cancelBtnText,
      confirmBtnColor: confirmBtnColor ?? AppColors.error,
    );
  }

  @override
  State<SweetAlert> createState() => _SweetAlertState();
}

class _SweetAlertState extends State<SweetAlert> with SingleTickerProviderStateMixin {
  late final AnimationController _iconAnimController;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _iconAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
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

  Color get _color {
    switch (widget.type) {
      case SweetAlertType.success:
        return const Color(0xFF10B981);
      case SweetAlertType.error:
        return const Color(0xFFEF4444);
      case SweetAlertType.warning:
        return const Color(0xFFF59E0B);
      case SweetAlertType.info:
        return const Color(0xFF3B82F6);
      case SweetAlertType.question:
        return const Color(0xFF6366F1);
    }
  }

  Widget _buildSweetAlertIcon() {
    final color = _color;
    IconData iconData;
    switch (widget.type) {
      case SweetAlertType.success:
        iconData = Icons.check_rounded;
        break;
      case SweetAlertType.error:
        iconData = Icons.close_rounded;
        break;
      case SweetAlertType.warning:
        iconData = Icons.priority_high_rounded;
        break;
      case SweetAlertType.info:
        iconData = Icons.info_outline_rounded;
        break;
      case SweetAlertType.question:
        iconData = Icons.help_outline_rounded;
        break;
    }

    return ScaleTransition(
      scale: _scaleAnimation,
      child: Container(
        width: 82,
        height: 82,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.12),
          border: Border.all(
            color: color.withValues(alpha: 0.75),
            width: 3.5,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.25),
              blurRadius: 24,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Center(
          child: Icon(
            iconData,
            color: color,
            size: 46,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    final confirmColor = widget.confirmBtnColor ?? color;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 380,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: color.withValues(alpha: 0.25),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 36,
                offset: const Offset(0, 14),
              ),
              BoxShadow(
                color: color.withValues(alpha: 0.12),
                blurRadius: 28,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // SweetAlert2 Icon
              _buildSweetAlertIcon(),
              const SizedBox(height: 20),

              // Title
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.3,
                  height: 1.2,
                ),
              ),

              // Message
              if (widget.message != null && widget.message!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  widget.message!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],

              // Custom content widget (if provided)
              if (widget.contentWidget != null) ...[
                const SizedBox(height: 18),
                widget.contentWidget!,
              ],

              const SizedBox(height: 24),

              // Buttons (SweetAlert2 style)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.cancelBtnText != null) ...[
                    Expanded(
                      child: TextButton(
                        onPressed: widget.onCancel ?? () => Navigator.of(context).pop(false),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          backgroundColor: AppColors.surfaceElevated,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: AppColors.border),
                          ),
                        ),
                        child: Text(
                          widget.cancelBtnText!,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: ElevatedButton(
                      onPressed: widget.onConfirm ?? () => Navigator.of(context).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: confirmColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        shadowColor: confirmColor.withValues(alpha: 0.4),
                      ),
                      child: Text(
                        widget.confirmBtnText,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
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
    );
  }
}

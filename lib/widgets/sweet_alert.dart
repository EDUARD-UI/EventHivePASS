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

  /// Muestra una alerta estilo SweetAlert2 con animación elástica y diseño responsivo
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
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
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
              if (Navigator.of(dialogContext, rootNavigator: true).canPop()) {
                Navigator.of(dialogContext, rootNavigator: true).pop(true);
              }
              onConfirm?.call();
            },
            onCancel: () {
              if (Navigator.of(dialogContext, rootNavigator: true).canPop()) {
                Navigator.of(dialogContext, rootNavigator: true).pop(false);
              }
              onCancel?.call();
            },
            confirmBtnColor: confirmBtnColor,
          ),
        );
      },
      transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
        final isReverse = animation.status == AnimationStatus.reverse;
        final curve = isReverse ? Curves.easeInCubic : Curves.easeOutBack;
        final curvedValue = curve.transform(animation.value);

        return Transform.scale(
          scale: (0.75 + (0.25 * curvedValue)).clamp(0.0, 1.2),
          child: Opacity(
            opacity: animation.value.clamp(0.0, 1.0),
            child: child,
          ),
        );
      },
    );
  }

  /// Alerta de Éxito
  static Future<bool?> showSuccess(
    BuildContext context, {
    required String title,
    String? message,
    String confirmBtnText = 'Entendido',
    VoidCallback? onConfirm,
    bool barrierDismissible = true,
  }) {
    return show(
      context,
      type: SweetAlertType.success,
      title: title,
      message: message,
      confirmBtnText: confirmBtnText,
      onConfirm: onConfirm,
      barrierDismissible: barrierDismissible,
    );
  }

  /// Alerta de Error
  static Future<bool?> showError(
    BuildContext context, {
    required String title,
    String? message,
    String confirmBtnText = 'Entendido',
    VoidCallback? onConfirm,
    bool barrierDismissible = true,
  }) {
    return show(
      context,
      type: SweetAlertType.error,
      title: title,
      message: message,
      confirmBtnText: confirmBtnText,
      onConfirm: onConfirm,
      barrierDismissible: barrierDismissible,
    );
  }

  /// Alerta de Advertencia
  static Future<bool?> showWarning(
    BuildContext context, {
    required String title,
    String? message,
    String confirmBtnText = 'Entendido',
    VoidCallback? onConfirm,
    bool barrierDismissible = true,
  }) {
    return show(
      context,
      type: SweetAlertType.warning,
      title: title,
      message: message,
      confirmBtnText: confirmBtnText,
      onConfirm: onConfirm,
      barrierDismissible: barrierDismissible,
    );
  }

  /// Alerta de Información
  static Future<bool?> showInfo(
    BuildContext context, {
    required String title,
    String? message,
    String confirmBtnText = 'Aceptar',
    VoidCallback? onConfirm,
    bool barrierDismissible = true,
  }) {
    return show(
      context,
      type: SweetAlertType.info,
      title: title,
      message: message,
      confirmBtnText: confirmBtnText,
      onConfirm: onConfirm,
      barrierDismissible: barrierDismissible,
    );
  }

  /// Alerta de Confirmación con botones de Aceptar y Cancelar
  static Future<bool?> showConfirm(
    BuildContext context, {
    required String title,
    String? message,
    String confirmBtnText = 'Sí, continuar',
    String cancelBtnText = 'Cancelar',
    Color? confirmBtnColor,
    bool barrierDismissible = false,
  }) {
    return show(
      context,
      type: SweetAlertType.question,
      title: title,
      message: message,
      confirmBtnText: confirmBtnText,
      cancelBtnText: cancelBtnText,
      confirmBtnColor: confirmBtnColor ?? AppColors.error,
      barrierDismissible: barrierDismissible,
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
        return const Color(0xFF8B5CF6);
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
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.12),
          border: Border.all(
            color: color.withValues(alpha: 0.8),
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
            size: 44,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    final confirmColor = widget.confirmBtnColor ?? color;
    final screenHeight = MediaQuery.of(context).size.height;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 390),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: color.withValues(alpha: 0.3),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.55),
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
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: screenHeight * 0.85),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // SweetAlert2 Animated Icon
                  _buildSweetAlertIcon(),
                  const SizedBox(height: 18),

                  // Title
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.3,
                      height: 1.25,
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

                  // Custom content widget
                  if (widget.contentWidget != null) ...[
                    const SizedBox(height: 16),
                    widget.contentWidget!,
                  ],

                  const SizedBox(height: 22),

                  // Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.cancelBtnText != null) ...[
                        Expanded(
                          child: TextButton(
                            onPressed: () {
                              if (widget.onCancel != null) {
                                widget.onCancel!();
                              } else if (Navigator.of(context, rootNavigator: true).canPop()) {
                                Navigator.of(context, rootNavigator: true).pop(false);
                              }
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                              backgroundColor: AppColors.surfaceElevated,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(color: AppColors.border),
                              ),
                            ),
                            child: Text(
                              widget.cancelBtnText!,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            if (widget.onConfirm != null) {
                              widget.onConfirm!();
                            } else if (Navigator.of(context, rootNavigator: true).canPop()) {
                              Navigator.of(context, rootNavigator: true).pop(true);
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: confirmColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            shadowColor: confirmColor.withValues(alpha: 0.35),
                          ),
                          child: Text(
                            widget.confirmBtnText,
                            style: const TextStyle(
                              fontSize: 14,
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
        ),
      ),
    );
  }
}

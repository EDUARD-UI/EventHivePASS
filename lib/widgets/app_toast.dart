import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

enum ToastType { success, error, warning, info }

class AppToast {
  static void show(
    BuildContext context, {
    required String message,
    ToastType type = ToastType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    Color bg;
    Color border;
    IconData icon;

    switch (type) {
      case ToastType.success:
        bg = const Color(0xFF064E3B);
        border = AppColors.success;
        icon = Icons.check_circle_outline_rounded;
        break;
      case ToastType.error:
        bg = const Color(0xFF7F1D1D);
        border = AppColors.error;
        icon = Icons.error_outline_rounded;
        break;
      case ToastType.warning:
        bg = const Color(0xFF78350F);
        border = AppColors.warning;
        icon = Icons.warning_amber_rounded;
        break;
      case ToastType.info:
        bg = const Color(0xFF1E283A);
        border = AppColors.primary;
        icon = Icons.info_outline_rounded;
        break;
    }

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        elevation: 6,
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        duration: duration,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.all(16),
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: border.withValues(alpha: 0.2),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(icon, color: border, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

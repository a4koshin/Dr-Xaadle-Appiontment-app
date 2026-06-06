import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import '../app/theme/appColors.dart';
import '../app/theme/appIcons.dart';

class AppToast {
  static final FToast _fToast = FToast();

  static void showSuccess(String message) {
    final ctx = Get.overlayContext;
    if (ctx == null) return;
    _fToast.init(ctx);
    _fToast.removeCustomToast();
    _fToast.showToast(
      child: _ToastCard(
        message: message,
        icon: AppIcons.success,
        color: AppColors.success,
      ),
      gravity: ToastGravity.BOTTOM,
      toastDuration: const Duration(seconds: 3),
    );
  }

  static void showError(String message) {
    final ctx = Get.overlayContext;
    if (ctx == null) return;
    _fToast.init(ctx);
    _fToast.removeCustomToast();
    _fToast.showToast(
      child: _ToastCard(
        message: message,
        icon: AppIcons.cancel,
        color: AppColors.error,
      ),
      gravity: ToastGravity.BOTTOM,
      toastDuration: const Duration(seconds: 3),
    );
  }
}

class _ToastCard extends StatelessWidget {
  final String message;
  final IconData icon;
  final Color color;

  const _ToastCard({
    required this.message,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              message,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

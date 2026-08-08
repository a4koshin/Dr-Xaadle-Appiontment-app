import 'package:flutter/material.dart';

import '../design/app_colors.dart';
import '../design/app_iconly_icons.dart';
import '../screens/patient/widgets/patient_profile_menu_tile.dart';
import 'app_confirm_dialog.dart';

/// Profile logout row — same tile pattern as Delete account.
class LogoutButton extends StatelessWidget {
  const LogoutButton({
    super.key,
    required this.onLogout,
    this.isLoading = false,
    this.label = 'Log out',
    this.subtitle = 'Sign out of your account',
    this.confirmTitle = 'Log out?',
    this.confirmMessage =
        'You will need to sign in again to access your account.',
    this.confirmLabel = 'Log out',
    this.alignment = Alignment.center,
  });

  final VoidCallback onLogout;
  final bool isLoading;
  final String label;
  final String subtitle;
  final String confirmTitle;
  final String confirmMessage;
  final String confirmLabel;
  final Alignment alignment;

  Future<void> _handleTap(BuildContext context) async {
    if (isLoading) {
      return;
    }

    final confirmed = await AppConfirmDialog.show(
      context,
      title: confirmTitle,
      message: confirmMessage,
      confirmLabel: confirmLabel,
    );

    if (confirmed == true && context.mounted) {
      onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PatientProfileMenuTile(
      icon: AppIconly.logout,
      title: label,
      subtitle: subtitle,
      showDivider: false,
      showChevron: false,
      iconBackgroundColor: AppColors.errorLight,
      iconColor: AppColors.error,
      titleColor: AppColors.error,
      isLoading: isLoading,
      onTap: () => _handleTap(context),
    );
  }
}

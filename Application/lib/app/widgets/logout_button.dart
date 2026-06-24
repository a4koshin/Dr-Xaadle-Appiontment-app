import 'package:flutter/material.dart';

import '../design/app_colors.dart';
import '../design/app_iconly_icons.dart';
import '../screens/patient/widgets/patient_profile_menu_tile.dart';
import 'app_confirm_dialog.dart';

/// Log out action using the profile menu card pattern.
class LogoutButton extends StatelessWidget {
  const LogoutButton({
    super.key,
    required this.onLogout,
    this.isLoading = false,
    this.confirmTitle = 'Log out?',
    this.confirmMessage =
        'You will need to sign in again to access your account.',
    this.confirmLabel = 'Log out',
  });

  final VoidCallback onLogout;
  final bool isLoading;
  final String confirmTitle;
  final String confirmMessage;
  final String confirmLabel;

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

    if (confirmed == true) {
      onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PatientProfileMenuCard(
      children: [
        PatientProfileMenuTile(
          icon: AppIconly.logout,
          title: 'Log out',
          subtitle: 'Sign out of your account',
          iconBackgroundColor: AppColors.errorLight,
          iconColor: AppColors.error,
          titleColor: AppColors.error,
          showChevron: false,
          showDivider: false,
          isLoading: isLoading,
          onTap: () => _handleTap(context),
        ),
      ],
    );
  }
}

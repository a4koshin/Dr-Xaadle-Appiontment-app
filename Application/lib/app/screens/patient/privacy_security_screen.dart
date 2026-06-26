import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/auth_provider.dart';
import '../../widgets/app_confirm_dialog.dart';
import '../../widgets/delete_account_helper.dart';
import '../../../router/app_router.dart';
import 'widgets/patient_profile_menu_tile.dart';

class PrivacySecurityScreen extends StatelessWidget {
  const PrivacySecurityScreen({super.key});

  Future<void> _logoutAllDevices(BuildContext context) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Log out all devices?',
      message:
          'This will sign you out on every device where your account is active.',
      confirmLabel: 'Log out',
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.logout(logoutAll: true);

    if (!context.mounted) {
      return;
    }

    if (success) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) {
          return;
        }
        AppRouter.goLogin(context);
      });
    } else if (authProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authProvider.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _PrivacySecurityHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Consumer<AuthProvider>(
                  builder: (context, authProvider, child) {
                    final user = authProvider.currentUser;
                    final hasEmail =
                        user?.email != null && user!.email!.trim().isNotEmpty;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _PrivacyHeroBanner(),
                        const SizedBox(height: 24),
                        Text(
                          'How we protect you',
                          style: AppTextStyles.label.copyWith(
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const _PrivacyInfoCard(
                          icon: AppIconly.chat,
                          title: 'Encrypted messages',
                          description:
                              'Chat with your doctor is private and protected during consultations.',
                        ),
                        const SizedBox(height: 10),
                        const _PrivacyInfoCard(
                          icon: AppIconly.heart,
                          title: 'Health data',
                          description:
                              'Your medical profile is only shared with doctors you consult.',
                        ),
                        const SizedBox(height: 10),
                        const _PrivacyInfoCard(
                          icon: AppIconly.video,
                          title: 'Secure video calls',
                          description:
                              'Consultations use encrypted connections with verified access tokens.',
                        ),
                        const SizedBox(height: 10),
                        const _PrivacyInfoCard(
                          icon: AppIconly.wallet,
                          title: 'Payment security',
                          description:
                              'Payments are processed through EVC Plus with OTP confirmation.',
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Account security',
                          style: AppTextStyles.label.copyWith(
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        PatientProfileMenuCard(
                          children: [
                            PatientProfileMenuTile(
                              icon: AppIconly.person,
                              title: 'Update contact details',
                              subtitle: 'Phone number and email',
                              onTap: () {
                                AppRouter.goPersonalInformation(context);
                              },
                            ),
                            if (hasEmail)
                              PatientProfileMenuTile(
                                icon: AppIconly.shield,
                                title: 'Reset password',
                                subtitle: 'Send a code to your email',
                                onTap: () {
                                  AppRouter.goForgotPassword(context);
                                },
                              ),
                            PatientProfileMenuTile(
                              icon: AppIconly.logout,
                              title: 'Log out all devices',
                              subtitle: 'Sign out everywhere',
                              onTap: () => _logoutAllDevices(context),
                            ),
                            PatientProfileMenuTile(
                              icon: Icons.delete_outline_rounded,
                              title: 'Delete account',
                              subtitle: 'Permanently remove your data',
                              iconBackgroundColor: AppColors.errorLight,
                              iconColor: AppColors.error,
                              titleColor: AppColors.error,
                              showChevron: false,
                              showDivider: false,
                              onTap: () => DeleteAccountHelper.run(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                AppIconly.info,
                                color: AppColors.primaryDark,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text.rich(
                                  TextSpan(
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.primaryDark,
                                      height: 1.45,
                                      fontSize: 13,
                                    ),
                                    children: const [
                                      TextSpan(
                                        text:
                                            'For medical emergencies, call ',
                                      ),
                                      TextSpan(
                                        text: '999',
                                        style: TextStyle(
                                        ),
                                      ),
                                      TextSpan(
                                        text:
                                            '. Dr. Xaadle is not an emergency service.',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivacySecurityHeader extends StatelessWidget {
  const _PrivacySecurityHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(12),
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    AppIconly.arrowBack,
                    color: AppColors.secondary,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          Text(
            'Privacy & security',
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontSize: 17,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyHeroBanner extends StatelessWidget {
  const _PrivacyHeroBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              AppIconly.shield,
              color: AppColors.primaryLight,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your privacy matters',
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.textOnSecondary,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'We keep your health information secure and only use it to provide care.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.heroMuted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyInfoCard extends StatelessWidget {
  const _PrivacyInfoCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

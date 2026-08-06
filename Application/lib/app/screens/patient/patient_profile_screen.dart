import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_fonts.dart';
import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/auth_provider.dart';
import '../../state/health_profile_provider.dart';
import '../../state/payment_preferences_provider.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../widgets/delete_account_helper.dart';
import '../../widgets/logout_button.dart';
import '../../../l10n/app_localizations.dart';
import '../../../router/app_router.dart';
import 'patient_formatters.dart';
import 'widgets/patient_profile_menu_tile.dart';
import 'widgets/patient_profile_summary_card.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PatientProfileScreen extends StatefulWidget {
  const PatientProfileScreen({super.key});

  @override
  State<PatientProfileScreen> createState() => _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfile();
    });
  }

  Future<void> _loadProfile() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.currentUser == null) {
      await authProvider.loadCurrentUser();
    }

    if (!mounted) {
      return;
    }

    await context.read<HealthProfileProvider>().loadMyProfile();

    if (!mounted) {
      return;
    }

    final userId = authProvider.currentUser?.id;
    if (userId != null) {
      await context.read<PaymentPreferencesProvider>().loadPreferences(
            userId: userId,
            fallbackPhone: authProvider.currentUser?.phone,
          );
    }
  }

  String _firstAllergy(String? allergies) {
    if (allergies == null || allergies.trim().isEmpty) {
      return '—';
    }
    final first = allergies.split(',').first.trim();
    return first.isEmpty ? '—' : first;
  }

  Future<void> _logout(BuildContext context) async {
    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.logout();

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
    }
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return ColoredBox(
      color: AppColors.background,
      child: Consumer3<AuthProvider, HealthProfileProvider,
          PaymentPreferencesProvider>(
        builder: (context, authProvider, healthProvider, paymentPrefs, child) {
          final user = authProvider.currentUser;

          if (user == null && authProvider.isLoading) {
            return const AppLoadingSpinner(message: 'Loading profile...');
          }

          if (user == null) {
            return Center(
              child: Text(
                'Not logged in.',
                style: AppTextStyles.bodySmall,
              ),
            );
          }

          final health = healthProvider.healthProfile;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: topInset),
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 0.h),
                child: Text(
                  'Profile',
                  style: AppTextStyles.heading2.copyWith(
                    color: AppColors.secondary,
                    fontSize: 22.sp,
                    fontWeight: AppFonts.light,
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadProfile,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 100 + bottomInset),
                    children: [
                      PatientProfileSummaryCard(
                        fullName: user.fullName,
                        metaLine: formatProfileMetaLine(
                          age: health?.age,
                          phone: user.phone,
                        ),
                        patientDisplayId: formatPatientDisplayId(user.id),
                        avatarUrl: user.avatarUrl,
                        avatarSeed: user.id,
                        bloodType: health?.bloodType,
                        weightLabel: health?.weight,
                        allergy: _firstAllergy(health?.allergies),
                        onEditTap: () {
                          AppRouter.goPersonalInformation(context);
                        },
                      ),
                      const _SectionHeader(label: 'ACCOUNT'),
                      _ProfileMenuRow(
                        icon: AppIconly.person,
                        title: 'Personal information',
                        subtitle: 'Name, age, contact',
                        onTap: () => AppRouter.goPersonalInformation(context),
                      ),
                      _ProfileMenuRow(
                        icon: AppIconly.heart,
                        title: 'Medical profile',
                        subtitle: 'Health history & allergies',
                        onTap: () => AppRouter.goMedicalProfile(context),
                      ),
                      _ProfileMenuRow(
                        icon: AppIconly.wallet,
                        title: 'Payment methods',
                        subtitle: 'Cards & mobile money',
                        onTap: () => AppRouter.goPaymentMethods(context),
                      ),
                      _ProfileMenuRow(
                        icon: AppIconly.labResults,
                        title: 'Payment history',
                        subtitle: 'Transactions & receipts',
                        onTap: () => AppRouter.goPaymentHistory(context),
                      ),
                      _ProfileMenuRow(
                        icon: AppIconly.medicines,
                        title: 'Prescriptions',
                        subtitle: 'Active & past scripts',
                        onTap: () => AppRouter.goPrescriptions(context),
                      ),
                      const _SectionHeader(label: 'SETTINGS'),
                      _ProfileMenuRow(
                        icon: AppIconly.notification,
                        title: 'Notifications',
                        subtitle: 'Appointments & updates',
                        onTap: () => AppRouter.goNotifications(context),
                      ),
                      _ProfileMenuRow(
                        icon: Icons.tune_rounded,
                        title: 'Notification preferences',
                        subtitle: 'SMS, push, and email settings',
                        onTap: () =>
                            AppRouter.goNotificationPreferences(context),
                      ),
                      _ProfileMenuRow(
                        icon: Icons.language_rounded,
                        title: AppLocalizations.of(context).languageMenuTitle,
                        subtitle:
                            AppLocalizations.of(context).languageMenuSubtitle,
                        onTap: () => AppRouter.goLanguageSettings(context),
                      ),
                      _ProfileMenuRow(
                        icon: AppIconly.shield,
                        title: 'Privacy & security',
                        subtitle: 'Password & data',
                        onTap: () => AppRouter.goPrivacySecurity(context),
                      ),
                      _ProfileMenuRow(
                        icon: Icons.delete_outline_rounded,
                        title: 'Delete account',
                        subtitle: 'Permanently remove your data',
                        destructive: true,
                        onTap: () => DeleteAccountHelper.run(context),
                      ),
                      SizedBox(height: 28.h),
                      LogoutButton(
                        isLoading: authProvider.isLoading,
                        onLogout: () => _logout(context),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 28.h, bottom: 8.h),
      child: Text(
        label,
        style: AppTextStyles.overline.copyWith(
          color: AppColors.textMuted,
          fontSize: 11.sp,
          fontWeight: AppFonts.light,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  const _ProfileMenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return PatientProfileMenuTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      showDivider: false,
      showChevron: !destructive,
      iconBackgroundColor:
          destructive ? AppColors.errorLight : AppColors.primaryLight,
      iconColor: destructive ? AppColors.error : AppColors.primary,
      titleColor: destructive ? AppColors.error : AppColors.secondary,
      onTap: onTap,
    );
  }
}

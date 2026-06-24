import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/auth_provider.dart';
import '../../state/health_profile_provider.dart';
import '../../state/payment_preferences_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import 'patient_formatters.dart';
import 'widgets/patient_profile_menu_tile.dart';
import 'widgets/patient_profile_summary_card.dart';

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

    await context.read<PaymentPreferencesProvider>().loadPreferences(
          fallbackPhone: authProvider.currentUser?.phone,
        );
  }

  String _paymentSubtitle(PaymentPreferencesProvider preferencesProvider) {
    final phone = preferencesProvider.evcPlusPhone;
    if (phone == null || phone.isEmpty) {
      return 'EVC Plus';
    }
    return 'EVC Plus • ${formatDisplayPhone(phone)}';
  }

  String _firstAllergy(String? allergies) {
    if (allergies == null || allergies.trim().isEmpty) {
      return '—';
    }
    final first = allergies.split(',').first.trim();
    return first.isEmpty ? '—' : first;
  }

  Future<void> _handleLogout() async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.logout();

    if (!mounted) {
      return;
    }

    AppRouter.goLogin(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceVariant,
      body: SafeArea(
        bottom: false,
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

            return RefreshIndicator(
              onRefresh: _loadProfile,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                children: [
                  Text(
                    'Profile',
                    style: AppTextStyles.heading3.copyWith(
                      color: AppColors.secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 20),
                  PatientProfileSummaryCard(
                    fullName: user.fullName,
                    patientId: formatPatientDisplayId(user.id),
                    metaLine: formatProfileMetaLine(
                      age: health?.age,
                      phone: user.phone,
                    ),
                    bloodType: health?.bloodType,
                    weightLabel: health?.weight,
                    allergy: _firstAllergy(health?.allergies),
                    onEditTap: () {
                      AppRouter.goPersonalInformation(context);
                    },
                  ),
                  const SizedBox(height: 16),
                  PatientProfileMenuCard(
                    children: [
                      PatientProfileMenuTile(
                        icon: AppIconly.person,
                        title: 'Personal information',
                        subtitle: 'Name, age, contact',
                        onTap: () {
                          AppRouter.goPersonalInformation(context);
                        },
                      ),
                      PatientProfileMenuTile(
                        icon: AppIconly.heart,
                        title: 'Medical profile',
                        subtitle: 'Vitals, conditions, allergies, blood type',
                        onTap: () {
                          AppRouter.goMedicalProfile(context);
                        },
                      ),
                      PatientProfileMenuTile(
                        icon: AppIconly.wallet,
                        title: 'Payment methods',
                        subtitle: _paymentSubtitle(paymentPrefs),
                        onTap: () {
                          AppRouter.goPaymentMethods(context);
                        },
                      ),
                      PatientProfileMenuTile(
                        icon: AppIconly.medicines,
                        title: 'My medicines',
                        subtitle: 'Active prescriptions',
                        onTap: () {
                          AppRouter.goPrescriptions(context);
                        },
                        showDivider: false,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  PatientProfileMenuCard(
                    children: [
                      PatientProfileMenuTile(
                        icon: AppIconly.notification,
                        title: 'Notifications',
                        onTap: () {
                          AppRouter.goNotifications(context);
                        },
                      ),
                      PatientProfileMenuTile(
                        icon: AppIconly.shield,
                        title: 'Privacy & security',
                        onTap: () {
                          AppRouter.goPrivacySecurity(context);
                        },
                      ),
                      PatientProfileMenuTile(
                        icon: AppIconly.info,
                        title: 'Help & support',
                        onTap: () {},
                        showDivider: false,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    label: 'Logout',
                    variant: AppButtonVariant.outline,
                    icon: AppIconly.logout,
                    isLoading: authProvider.isLoading,
                    onPressed:
                        authProvider.isLoading ? null : _handleLogout,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

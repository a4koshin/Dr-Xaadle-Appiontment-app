import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_fonts.dart';
import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/auth_provider.dart';
import '../../state/doctor_provider.dart';
import '../../state/review_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../widgets/delete_account_helper.dart';
import '../../widgets/logout_button.dart';
import '../patient/widgets/patient_profile_menu_tile.dart';
import '../patient/widgets/patient_profile_summary_card.dart';
import '../../../l10n/app_localizations.dart';
import '../../../router/app_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class DoctorProfileScreen extends StatefulWidget {
  const DoctorProfileScreen({super.key});

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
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

    await Future.wait([
      context.read<DoctorProvider>().loadProfile(),
      context.read<ReviewProvider>().loadReportedReviews(),
    ]);
  }

  void _openEditProfile() {
    AppRouter.goDoctorEditProfile(context);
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

  String _metaLine({String? specialization, String? phone}) {
    final parts = <String>[
      if (specialization != null && specialization.trim().isNotEmpty)
        specialization.trim(),
      if (phone != null && phone.trim().isNotEmpty) phone.trim(),
    ];
    return parts.isEmpty ? 'Doctor account' : parts.join(' • ');
  }

  String _ratingLabel(double? rating) {
    if (rating == null || rating <= 0) {
      return '—';
    }
    return rating.toStringAsFixed(1);
  }

  String _doctorDisplayId(String userId) {
    final suffix = userId.length > 5
        ? userId.substring(userId.length - 5).toUpperCase()
        : userId.toUpperCase();
    return 'DR-$suffix';
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final l10n = AppLocalizations.of(context);

    return ColoredBox(
      color: AppColors.background,
      child: Consumer3<AuthProvider, DoctorProvider, ReviewProvider>(
        builder: (context, authProvider, doctorProvider, reviewProvider, child) {
          final user = doctorProvider.doctorUser ?? authProvider.currentUser;
          final profile = doctorProvider.doctorUser?.doctorProfile;
          final reportedCount = reviewProvider.reportedReviews.length;

          if (user == null &&
              (authProvider.isLoading || doctorProvider.isLoading)) {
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
                    padding: EdgeInsets.fromLTRB(
                      20.w,
                      20.h,
                      20.w,
                      100 + bottomInset,
                    ),
                    children: [
                      if (doctorProvider.errorMessage != null)
                        Padding(
                          padding: EdgeInsets.only(bottom: 16.h),
                          child: AppErrorBox(
                            message: doctorProvider.errorMessage!,
                          ),
                        ),
                      PatientProfileSummaryCard(
                        fullName: user.fullName,
                        metaLine: _metaLine(
                          specialization: profile?.specialization,
                          phone: user.phone,
                        ),
                        patientDisplayId: _doctorDisplayId(user.id),
                        avatarUrl:
                            user.displayAvatarUrl ?? profile?.avatarUrl,
                        avatarSeed: user.id,
                        onEditTap: _openEditProfile,
                        stats: [
                          ProfileSummaryStat(
                            value: profile != null
                                ? '\$${profile.consultationFee.toStringAsFixed(0)}'
                                : '—',
                            label: 'Fee',
                          ),
                          ProfileSummaryStat(
                            value: _ratingLabel(profile?.rating),
                            label: 'Rating',
                          ),
                          ProfileSummaryStat(
                            value: profile != null && profile.experienceYears > 0
                                ? '${profile.experienceYears}y'
                                : '—',
                            label: 'Experience',
                          ),
                        ],
                      ),
                      const _SectionHeader(label: 'ACCOUNT'),
                      _ProfileMenuRow(
                        icon: AppIconly.person,
                        title: 'Personal information',
                        subtitle: 'Name, contact & practice details',
                        onTap: _openEditProfile,
                      ),
                      _ProfileMenuRow(
                        icon: AppIconly.calendar,
                        title: 'Schedule',
                        subtitle: 'Availability and time slots',
                        onTap: () => AppRouter.goDoctorAvailability(context),
                      ),
                      _ProfileMenuRow(
                        icon: Icons.insights_outlined,
                        title: 'Reports',
                        subtitle: 'Patients, visits and revenue',
                        onTap: () => AppRouter.goDoctorReports(context),
                      ),
                      _ProfileMenuRow(
                        icon: Icons.flag_outlined,
                        title: 'Reported reviews',
                        subtitle: reportedCount == 0
                            ? 'Flagged patient feedback'
                            : '$reportedCount flagged review${reportedCount == 1 ? '' : 's'}',
                        onTap: () =>
                            AppRouter.goDoctorReportedReviews(context),
                      ),
                      const _SectionHeader(label: 'SETTINGS'),
                      _ProfileMenuRow(
                        icon: AppIconly.notification,
                        title: 'Notifications',
                        subtitle: 'Appointments & updates',
                        onTap: () => AppRouter.goNotifications(context),
                      ),
                      _ProfileMenuRow(
                        icon: Icons.language_rounded,
                        title: l10n.languageMenuTitle,
                        subtitle: l10n.languageMenuSubtitle,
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

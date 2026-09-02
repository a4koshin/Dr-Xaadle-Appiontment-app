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
import '../../widgets/logout_button.dart';
import '../../widgets/delete_account_helper.dart';
import '../patient/patient_formatters.dart';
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
    await Future.wait([
      context.read<DoctorProvider>().loadProfile(),
      context.read<ReviewProvider>().loadReportedReviews(),
    ]);
  }

  void _openEditProfile() {
    AppRouter.goDoctorEditProfile(context);
  }

  Future<void> _logout(BuildContext context) async {
    final success = await context.read<AuthProvider>().logout();
    if (!context.mounted || !success) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) {
        return;
      }
      AppRouter.goLogin(context);
    });
  }

  String _metaLine({String? specialization, String? phone}) {
    final parts = <String>[
      if (specialization != null && specialization.trim().isNotEmpty)
        specialization.trim(),
      if (phone != null && phone.trim().isNotEmpty) phone.trim(),
    ];
    return parts.isEmpty ? '—' : parts.join(' • ');
  }

  String _ratingLabel(double? rating) {
    if (rating == null || rating <= 0) {
      return '—';
    }
    return rating.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final l10n = AppLocalizations.of(context);

    return ColoredBox(
      color: AppColors.background,
      child: Consumer2<DoctorProvider, ReviewProvider>(
        builder: (context, doctorProvider, reviewProvider, child) {
          final user = doctorProvider.doctorUser;
          final profile = user?.doctorProfile;
          final reportedCount = reviewProvider.reportedReviews.length;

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
                        fullName: user?.fullName ?? 'Doctor',
                        metaLine: _metaLine(
                          specialization: profile?.specialization,
                          phone: user?.phone,
                        ),
                        patientDisplayId: user != null
                            ? formatPatientDisplayId(user.id)
                            : '—',
                        avatarUrl: user?.displayAvatarUrl ?? profile?.avatarUrl,
                        avatarSeed: user?.id,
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
                            value: '$reportedCount',
                            label: 'Reports',
                          ),
                        ],
                      ),
                      const _SectionHeader(label: 'ACCOUNT'),
                      PatientProfileMenuCard(
                        children: [
                          _ProfileMenuRow(
                            icon: AppIconly.person,
                            title: 'Edit profile',
                            subtitle: 'Photo, name, contact & practice details',
                            onTap: _openEditProfile,
                            showDivider: false,
                          ),
                        ],
                      ),
                      const _SectionHeader(label: 'PRACTICE'),
                      PatientProfileMenuCard(
                        children: [
                          _ProfileMenuRow(
                            icon: AppIconly.calendar,
                            title: 'Schedule',
                            subtitle: 'Availability and time slots',
                            onTap: () =>
                                AppRouter.goDoctorAvailability(context),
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
                            showDivider: false,
                          ),
                        ],
                      ),
                      const _SectionHeader(label: 'PREFERENCES'),
                      PatientProfileMenuCard(
                        children: [
                          _ProfileMenuRow(
                            icon: AppIconly.notification,
                            title: 'Notifications',
                            subtitle: 'Appointments and updates',
                            onTap: () => AppRouter.goNotifications(context),
                          ),
                          _ProfileMenuRow(
                            icon: Icons.language_rounded,
                            title: l10n.languageMenuTitle,
                            subtitle: l10n.languageMenuSubtitle,
                            onTap: () =>
                                AppRouter.goLanguageSettings(context),
                            showDivider: false,
                          ),
                        ],
                      ),
                      const _SectionHeader(label: 'SECURITY'),
                      PatientProfileMenuCard(
                        children: [
                          _ProfileMenuRow(
                            icon: AppIconly.shield,
                            title: 'Privacy & security',
                            subtitle: 'Password and data',
                            onTap: () =>
                                AppRouter.goPrivacySecurity(context),
                          ),
                          _ProfileMenuRow(
                            icon: Icons.delete_outline_rounded,
                            title: 'Delete account',
                            subtitle: 'Permanently remove your data',
                            destructive: true,
                            showChevron: false,
                            onTap: () => DeleteAccountHelper.run(context),
                            showDivider: false,
                          ),
                        ],
                      ),
                      SizedBox(height: 16.h),
                      PatientProfileMenuCard(
                        children: [
                          Consumer<AuthProvider>(
                            builder: (context, authProvider, child) {
                              return LogoutButton(
                                isLoading: authProvider.isLoading,
                                onLogout: () => _logout(context),
                              );
                            },
                          ),
                        ],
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
      padding: EdgeInsets.only(top: 24.h, bottom: 8.h),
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
    this.showDivider = true,
    this.showChevron = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool destructive;
  final bool showDivider;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return PatientProfileMenuTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      showDivider: showDivider,
      showChevron: showChevron && !destructive,
      iconBackgroundColor:
          destructive ? AppColors.errorLight : AppColors.primaryLight,
      iconColor: destructive ? AppColors.error : AppColors.primary,
      titleColor: destructive ? AppColors.error : AppColors.secondary,
      onTap: onTap,
    );
  }
}

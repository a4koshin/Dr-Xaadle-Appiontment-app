import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../design/app_fonts.dart';
import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../services/upload_service.dart';
import '../../state/auth_provider.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/logout_button.dart';
import '../../widgets/delete_account_helper.dart';
import '../patient/patient_formatters.dart';
import '../patient/widgets/patient_profile_menu_tile.dart';
import '../../../router/app_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class DoctorProfileScreen extends StatefulWidget {
  const DoctorProfileScreen({super.key});

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  final _bioController = TextEditingController();
  final _specializationController = TextEditingController();
  final _feeController = TextEditingController();
  String? _avatarUrl;
  bool _isUploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfile();
    });
  }

  @override
  void dispose() {
    _bioController.dispose();
    _specializationController.dispose();
    _feeController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final doctorProvider = context.read<DoctorProvider>();
    await doctorProvider.loadProfile();
    if (!mounted) {
      return;
    }

    final profile = doctorProvider.doctorUser?.doctorProfile;
    if (profile == null) {
      return;
    }

    _bioController.text = profile.bio ?? '';
    _specializationController.text = profile.specialization;
    _feeController.text = profile.consultationFee.toStringAsFixed(0);
    setState(() {
      _avatarUrl = profile.avatarUrl;
    });
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );

    if (image == null || !mounted) {
      return;
    }

    setState(() {
      _isUploadingAvatar = true;
    });

    try {
      final uploadService = context.read<UploadService>();
      final url = await uploadService.uploadAvatar(image.path);
      if (!mounted) {
        return;
      }
      setState(() {
        _avatarUrl = url;
        _isUploadingAvatar = false;
      });
      // Persist immediately so the new avatar survives without a manual save.
      await context.read<DoctorProvider>().updateProfile({'avatarUrl': url});
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isUploadingAvatar = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Avatar upload failed: $error')),
      );
    }
  }

  Future<void> _saveProfile() async {
    final fee = double.tryParse(_feeController.text.trim());
    if (fee == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid consultation fee.')),
      );
      return;
    }

    final body = <String, dynamic>{
      'bio': _bioController.text.trim(),
      'specialization': _specializationController.text.trim(),
      'consultationFee': fee,
    };

    if (_avatarUrl != null && _avatarUrl!.isNotEmpty) {
      body['avatarUrl'] = _avatarUrl;
    }

    final success = await context.read<DoctorProvider>().updateProfile(body);
    if (success && mounted) {
      Navigator.of(context).maybePop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved.')),
      );
    }
  }

  void _openEditSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20.w,
            24.h,
            20.w,
            MediaQuery.viewInsetsOf(sheetContext).bottom + 24.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Edit profile',
                style: AppTextStyles.heading3.copyWith(
                  color: AppColors.secondary,
                  fontWeight: AppFonts.light,
                ),
              ),
              SizedBox(height: 20.h),
              AppTextField(
                controller: _specializationController,
                label: 'Specialization',
                hint: 'e.g. Internal Medicine',
              ),
              SizedBox(height: 16.h),
              AppTextField(
                controller: _feeController,
                label: 'Consultation fee',
                hint: 'e.g. 25',
                keyboardType: TextInputType.number,
              ),
              SizedBox(height: 16.h),
              AppTextField(
                controller: _bioController,
                label: 'Bio',
                hint: 'Tell patients about yourself',
                maxLines: 4,
              ),
              SizedBox(height: 24.h),
              Consumer<DoctorProvider>(
                builder: (context, doctorProvider, child) {
                  return AppButton(
                    label: 'Save profile',
                    isLoading: doctorProvider.isLoading,
                    onPressed: doctorProvider.isLoading ? null : _saveProfile,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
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

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return ColoredBox(
      color: AppColors.background,
      child: Consumer<DoctorProvider>(
        builder: (context, doctorProvider, child) {
          final user = doctorProvider.doctorUser;
          final profile = user?.doctorProfile;
          final isAccepting = profile?.isAcceptingConsultations ?? true;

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
                    padding:
                        EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 100 + bottomInset),
                    children: [
                      if (doctorProvider.errorMessage != null)
                        Padding(
                          padding: EdgeInsets.only(bottom: 16.h),
                          child: AppErrorBox(
                            message: doctorProvider.errorMessage!,
                          ),
                        ),
                      _DoctorSummaryCard(
                        fullName: user?.fullName ?? 'Doctor',
                        metaLine: _metaLine(
                          specialization: profile?.specialization,
                          phone: user?.phone,
                        ),
                        doctorDisplayId: user != null
                            ? formatPatientDisplayId(user.id)
                            : '—',
                        avatarUrl: _avatarUrl,
                        isUploadingAvatar: _isUploadingAvatar,
                        feeLabel: profile != null
                            ? '\$${profile.consultationFee.toStringAsFixed(0)}'
                            : '—',
                        specialization: profile?.specialization ?? '—',
                        statusLabel: isAccepting ? 'Online' : 'Offline',
                        onAvatarTap: _isUploadingAvatar ? null : _pickAvatar,
                        onEditTap: _openEditSheet,
                      ),
                      const _SectionHeader(label: 'PRACTICE'),
                      _AcceptingStatusRow(
                        isAccepting: isAccepting,
                        isSaving: doctorProvider.isLoading,
                        onChanged: (value) async {
                          await context
                              .read<DoctorProvider>()
                              .toggleAcceptingStatus(value);
                        },
                      ),
                      _ProfileMenuRow(
                        icon: AppIconly.calendar,
                        title: 'Schedule manager',
                        subtitle: 'Availability & time slots',
                        onTap: () => AppRouter.goDoctorAvailability(context),
                      ),
                      _ProfileMenuRow(
                        icon: AppIconly.category,
                        title: 'Services manager',
                        subtitle: 'Consultation types & pricing',
                        onTap: () => AppRouter.goDoctorServices(context),
                      ),
                      _ProfileMenuRow(
                        icon: AppIconly.danger,
                        title: 'Reported reviews',
                        subtitle: 'Flagged patient feedback',
                        onTap: () => AppRouter.goDoctorReportedReviews(context),
                      ),
                      const _SectionHeader(label: 'SETTINGS'),
                      _ProfileMenuRow(
                        icon: AppIconly.person,
                        title: 'Edit profile',
                        subtitle: 'Specialization, fee & bio',
                        onTap: _openEditSheet,
                      ),
                      _ProfileMenuRow(
                        icon: AppIconly.notification,
                        title: 'Notification preferences',
                        subtitle: 'SMS, push, and email settings',
                        onTap: () =>
                            AppRouter.goNotificationPreferences(context),
                      ),
                      _ProfileMenuRow(
                        icon: Icons.delete_outline_rounded,
                        title: 'Delete account',
                        subtitle: 'Permanently remove your data',
                        destructive: true,
                        onTap: () => DeleteAccountHelper.run(context),
                      ),
                      SizedBox(height: 28.h),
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
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _metaLine({String? specialization, String? phone}) {
    final parts = <String>[
      if (specialization != null && specialization.trim().isNotEmpty)
        specialization.trim(),
      if (phone != null && phone.trim().isNotEmpty) phone.trim(),
    ];
    return parts.isEmpty ? '—' : parts.join(' • ');
  }
}

class _DoctorSummaryCard extends StatelessWidget {
  const _DoctorSummaryCard({
    required this.fullName,
    required this.metaLine,
    required this.doctorDisplayId,
    required this.feeLabel,
    required this.specialization,
    required this.statusLabel,
    this.avatarUrl,
    this.isUploadingAvatar = false,
    this.onAvatarTap,
    this.onEditTap,
  });

  final String fullName;
  final String metaLine;
  final String doctorDisplayId;
  final String feeLabel;
  final String specialization;
  final String statusLabel;
  final String? avatarUrl;
  final bool isUploadingAvatar;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onEditTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Avatar(
              fullName: fullName,
              avatarUrl: avatarUrl,
              isUploading: isUploadingAvatar,
              onTap: onAvatarTap,
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          fullName,
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: AppColors.secondary,
                            fontSize: 17.sp,
                            fontWeight: AppFonts.light,
                          ),
                        ),
                      ),
                      if (onEditTap != null) ...[
                        SizedBox(width: 8.w),
                        _EditButton(onTap: onEditTap!),
                      ],
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    metaLine,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 13.sp,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    'ID $doctorDisplayId',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 13.sp,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 20.h),
        _StatsRow(
          fee: feeLabel,
          specialization: specialization,
          status: statusLabel,
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.fullName,
    this.avatarUrl,
    this.isUploading = false,
    this.onTap,
  });

  final String fullName;
  final String? avatarUrl;
  final bool isUploading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final avatar = avatarUrl != null && avatarUrl!.isNotEmpty
        ? ClipRRect(
            borderRadius: BorderRadius.circular(28.r),
            child: AppNetworkImage(
              imageUrl: avatarUrl!,
              width: 56.w,
              height: 56.h,
              fit: BoxFit.cover,
            ),
          )
        : CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.primary,
            child: Text(
              initialsFromName(fullName),
              style: AppTextStyles.label.copyWith(
                color: AppColors.textOnPrimary,
                fontSize: 16.sp,
                fontWeight: AppFonts.light,
              ),
            ),
          );

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            bottom: -2,
            right: -2,
            child: Container(
              width: 22.w,
              height: 22.w,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.background, width: 2),
              ),
              child: isUploading
                  ? Padding(
                      padding: EdgeInsets.all(4.r),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.textOnPrimary,
                      ),
                    )
                  : Icon(
                      Icons.camera_alt_rounded,
                      size: 11.sp,
                      color: AppColors.textOnPrimary,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditButton extends StatelessWidget {
  const _EditButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.fieldFill,
      borderRadius: BorderRadius.circular(10.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: SizedBox(
          width: 34.w,
          height: 34.h,
          child: Icon(
            AppIconly.edit,
            size: 16.sp,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.fee,
    required this.specialization,
    required this.status,
  });

  final String fee;
  final String specialization;
  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.border),
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      padding: EdgeInsets.symmetric(vertical: 16.h),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _StatColumn(value: fee, label: 'Fee'),
            ),
            const _VerticalRule(),
            Expanded(
              child: _StatColumn(value: specialization, label: 'Specialty'),
            ),
            const _VerticalRule(),
            Expanded(
              child: _StatColumn(value: status, label: 'Status'),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerticalRule extends StatelessWidget {
  const _VerticalRule();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1.w,
      color: AppColors.border,
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(
              color: AppColors.secondary,
              fontSize: 15.sp,
              fontWeight: AppFonts.light,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textMuted,
              fontSize: 12.sp,
            ),
          ),
        ],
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

class _AcceptingStatusRow extends StatelessWidget {
  const _AcceptingStatusRow({
    required this.isAccepting,
    required this.isSaving,
    required this.onChanged,
  });

  final bool isAccepting;
  final bool isSaving;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Row(
        children: [
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(
              Icons.power_settings_new_rounded,
              color: isAccepting ? AppColors.primary : AppColors.textMuted,
              size: 20.sp,
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAccepting ? "You're online" : "You're offline",
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.secondary,
                    fontSize: 15.sp,
                    fontWeight: AppFonts.light,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  isAccepting
                      ? 'Accepting consultations'
                      : 'Not accepting new consultations',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: isAccepting,
            onChanged: isSaving ? null : onChanged,
          ),
        ],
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

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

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
import '../patient/widgets/patient_profile_menu_tile.dart';
import '../../../router/app_router.dart';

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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved.')),
      );
    }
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
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Doctor profile'),
      ),
      body: Consumer<DoctorProvider>(
        builder: (context, doctorProvider, child) {
          final user = doctorProvider.doctorUser;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
            children: [
              if (doctorProvider.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: AppErrorBox(message: doctorProvider.errorMessage!),
                ),
              Center(
                child: GestureDetector(
                  onTap: _isUploadingAvatar ? null : _pickAvatar,
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(60),
                        child: _avatarUrl != null && _avatarUrl!.isNotEmpty
                            ? AppNetworkImage(
                                imageUrl: _avatarUrl!,
                                width: 120,
                                height: 120,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                width: 120,
                                height: 120,
                                color: AppColors.fieldFill,
                                child: const Icon(
                                  Icons.person_rounded,
                                  size: 56,
                                  color: AppColors.textMuted,
                                ),
                              ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primary,
                          child: _isUploadingAvatar
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.textOnPrimary,
                                  ),
                                )
                              : const Icon(
                                  Icons.camera_alt_rounded,
                                  size: 18,
                                  color: AppColors.textOnPrimary,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Tap to upload avatar',
                  style: AppTextStyles.caption,
                ),
              ),
              if (user != null) ...[
                const SizedBox(height: 12),
                Center(
                  child: Text(user.fullName, style: AppTextStyles.heading3),
                ),
              ],
              const SizedBox(height: 24),
              _AcceptingStatusCard(
                isAccepting:
                    user?.doctorProfile?.isAcceptingConsultations ?? true,
                isSaving: doctorProvider.isLoading,
                onChanged: (value) async {
                  await context
                      .read<DoctorProvider>()
                      .toggleAcceptingStatus(value);
                },
              ),
              const SizedBox(height: 24),
              AppTextField(
                controller: _specializationController,
                label: 'Specialization',
                hint: 'e.g. Internal Medicine',
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _feeController,
                label: 'Consultation fee',
                hint: 'e.g. 25',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _bioController,
                label: 'Bio',
                hint: 'Tell patients about yourself',
                maxLines: 4,
              ),
              const SizedBox(height: 24),
              _MenuItem(
                icon: AppIconly.calendar,
                label: 'Schedule manager',
                onTap: () {
                  AppRouter.goDoctorAvailability(context);
                },
              ),
              _MenuItem(
                icon: AppIconly.category,
                label: 'Services manager',
                onTap: () {
                  AppRouter.goDoctorServices(context);
                },
              ),
              _MenuItem(
                icon: AppIconly.danger,
                label: 'Reported reviews',
                onTap: () {
                  AppRouter.goDoctorReportedReviews(context);
                },
              ),
              _MenuItem(
                icon: AppIconly.notification,
                label: 'Notification preferences',
                onTap: () {
                  AppRouter.goNotificationPreferences(context);
                },
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Save profile',
                isLoading: doctorProvider.isLoading,
                onPressed: doctorProvider.isLoading ? null : _saveProfile,
              ),
              const SizedBox(height: 28),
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
              const SizedBox(height: 28),
              Consumer<AuthProvider>(
                builder: (context, authProvider, child) {
                  return LogoutButton(
                    isLoading: authProvider.isLoading,
                    onLogout: () => _logout(context),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AcceptingStatusCard extends StatelessWidget {
  const _AcceptingStatusCard({
    required this.isAccepting,
    required this.isSaving,
    required this.onChanged,
  });

  final bool isAccepting;
  final bool isSaving;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: isAccepting ? AppColors.primary : AppColors.textMuted,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAccepting ? "You're online" : "You're offline",
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isAccepting
                      ? 'Accepting consultations'
                      : 'Not accepting new consultations',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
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

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: AppTextStyles.label)),
            const Icon(AppIconly.chevronRight, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

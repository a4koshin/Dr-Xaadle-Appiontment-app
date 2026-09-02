import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_fonts.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../services/upload_service.dart';
import '../../state/auth_provider.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../widgets/app_text_field.dart';
import '../patient/patient_formatters.dart';
import '../patient/widgets/doctor_avatar.dart';
import '../patient/widgets/patient_profile_menu_tile.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class DoctorEditProfileScreen extends StatefulWidget {
  const DoctorEditProfileScreen({super.key});

  @override
  State<DoctorEditProfileScreen> createState() =>
      _DoctorEditProfileScreenState();
}

class _DoctorEditProfileScreenState extends State<DoctorEditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _specializationController = TextEditingController();
  final _feeController = TextEditingController();
  final _bioController = TextEditingController();

  String? _avatarUrl;
  String? _doctorDisplayId;
  bool _isUploadingAvatar = false;
  bool _isSaving = false;
  bool _isLoadingInitial = true;
  String? _errorMessage;
  String? _displayName;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _specializationController.dispose();
    _feeController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final authProvider = context.read<AuthProvider>();
    final doctorProvider = context.read<DoctorProvider>();

    if (authProvider.currentUser == null) {
      await authProvider.loadCurrentUser();
    }

    if (doctorProvider.doctorUser == null) {
      await doctorProvider.loadProfile();
    }

    if (!mounted) {
      return;
    }

    final user = doctorProvider.doctorUser ?? authProvider.currentUser;
    final profile = user?.doctorProfile;
    if (user == null) {
      return;
    }

    _fullNameController.text = user.fullName;
    _phoneController.text = phoneLocalPart(user.phone);
    _emailController.text = user.email ?? '';
    _avatarUrl = user.displayAvatarUrl ?? profile?.avatarUrl;
    _doctorDisplayId = formatPatientDisplayId(user.id);

    if (profile != null) {
      _specializationController.text = profile.specialization;
      _feeController.text = profile.consultationFee.toStringAsFixed(0);
      _bioController.text = profile.bio ?? '';
    }

    setState(() {
      _displayName = user.fullName;
      _isLoadingInitial = false;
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
      setState(() {
        _isUploadingAvatar = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Photo upload failed: $error')),
        );
      }
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final authProvider = context.read<AuthProvider>();
    final doctorProvider = context.read<DoctorProvider>();

    final normalizedPhone = normalizePhoneNumber(_phoneController.text.trim());
    final email = _emailController.text.trim();
    final fee = double.tryParse(_feeController.text.trim());

    if (fee == null || fee < 0) {
      setState(() {
        _isSaving = false;
        _errorMessage = 'Enter a valid consultation fee.';
      });
      return;
    }

    final profileSuccess = await authProvider.updateProfile(
      fullName: _fullNameController.text.trim(),
      phone: normalizedPhone,
      email: email.isEmpty ? null : email,
      avatarUrl: _avatarUrl,
    );

    if (!profileSuccess) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
        _errorMessage = authProvider.errorMessage;
      });
      return;
    }

    final doctorBody = <String, dynamic>{
      'specialization': _specializationController.text.trim(),
      'consultationFee': fee,
      'bio': _bioController.text.trim(),
    };

    if (_avatarUrl != null && _avatarUrl!.isNotEmpty) {
      doctorBody['avatarUrl'] = _avatarUrl;
    }

    final doctorSuccess = await doctorProvider.updateProfile(doctorBody);

    if (!mounted) {
      return;
    }

    setState(() {
      _isSaving = false;
      if (!doctorSuccess) {
        _errorMessage = doctorProvider.errorMessage;
        return;
      }
    });

    if (doctorSuccess) {
      await authProvider.refreshCurrentUser();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated.')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = _isLoadingInitial;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _EditProfileHeader(),
            Expanded(
              child: isLoading
                  ? const AppLoadingSpinner(message: 'Loading profile...')
                  : SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 24.h),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _AvatarCard(
                              name: _displayName ?? 'Doctor',
                              avatarUrl: _avatarUrl,
                              doctorDisplayId: _doctorDisplayId,
                              isUploading: _isUploadingAvatar,
                              onTap: _isUploadingAvatar ? null : _pickAvatar,
                            ),
                            const _SectionLabel(label: 'BASIC INFORMATION'),
                            PatientProfileMenuCard(
                              children: [
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    16.w,
                                    16.h,
                                    16.w,
                                    0.h,
                                  ),
                                  child: AppTextField(
                                    controller: _fullNameController,
                                    label: 'Full name',
                                    hint: 'Dr. Jane Smith',
                                    textInputAction: TextInputAction.next,
                                    validator: (value) {
                                      final name = value?.trim() ?? '';
                                      if (name.length < 2) {
                                        return 'Name must be at least 2 characters';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    16.w,
                                    16.h,
                                    16.w,
                                    16.h,
                                  ),
                                  child: AppTextField(
                                    controller: _specializationController,
                                    label: 'Specialization',
                                    hint: 'e.g. Internal Medicine',
                                    textInputAction: TextInputAction.next,
                                    validator: (value) {
                                      final spec = value?.trim() ?? '';
                                      if (spec.length < 2) {
                                        return 'Specialization is required';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const _SectionLabel(label: 'CONTACT'),
                            PatientProfileMenuCard(
                              children: [
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    16.w,
                                    16.h,
                                    16.w,
                                    0.h,
                                  ),
                                  child: Text(
                                    'Phone number',
                                    style: AppTextStyles.label,
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    16.w,
                                    6.h,
                                    16.w,
                                    0.h,
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.fieldFill,
                                      borderRadius: BorderRadius.circular(12.r),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12.w,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          AppIconly.phone,
                                          size: 18.sp,
                                          color: AppColors.textMuted,
                                        ),
                                        SizedBox(width: 8.w),
                                        Text(
                                          '+252',
                                          style: AppTextStyles.label.copyWith(
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        SizedBox(width: 8.w),
                                        Expanded(
                                          child: TextFormField(
                                            controller: _phoneController,
                                            keyboardType: TextInputType.phone,
                                            textInputAction:
                                                TextInputAction.next,
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                            ],
                                            style: AppTextStyles.body,
                                            decoration: InputDecoration(
                                              hintText: '618 555 0142',
                                              border: InputBorder.none,
                                              enabledBorder: InputBorder.none,
                                              focusedBorder: InputBorder.none,
                                              contentPadding:
                                                  EdgeInsets.symmetric(
                                                vertical: 14.h,
                                              ),
                                            ),
                                            validator: (value) {
                                              final normalized =
                                                  normalizePhoneNumber(
                                                value?.trim() ?? '',
                                              );
                                              if (normalized.length < 11) {
                                                return 'Enter a valid phone number';
                                              }
                                              return null;
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    16.w,
                                    16.h,
                                    16.w,
                                    16.h,
                                  ),
                                  child: AppTextField(
                                    controller: _emailController,
                                    label: 'Email (optional)',
                                    hint: 'you@example.com',
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    validator: (value) {
                                      final email = value?.trim() ?? '';
                                      if (email.isEmpty) {
                                        return null;
                                      }
                                      final emailPattern = RegExp(
                                        r'^[^@]+@[^@]+\.[^@]+$',
                                      );
                                      if (!emailPattern.hasMatch(email)) {
                                        return 'Enter a valid email address';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const _SectionLabel(label: 'PRACTICE'),
                            PatientProfileMenuCard(
                              children: [
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    16.w,
                                    16.h,
                                    16.w,
                                    0.h,
                                  ),
                                  child: AppTextField(
                                    controller: _feeController,
                                    label: 'Consultation fee (USD)',
                                    hint: 'e.g. 25',
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.next,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'^\d+\.?\d{0,2}'),
                                      ),
                                    ],
                                    validator: (value) {
                                      final fee =
                                          double.tryParse(value?.trim() ?? '');
                                      if (fee == null || fee < 0) {
                                        return 'Enter a valid fee';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    16.w,
                                    16.h,
                                    16.w,
                                    16.h,
                                  ),
                                  child: AppTextField(
                                    controller: _bioController,
                                    label: 'Bio',
                                    hint: 'Tell patients about your experience',
                                    maxLines: 4,
                                    textInputAction: TextInputAction.newline,
                                  ),
                                ),
                              ],
                            ),
                            if (_errorMessage != null) ...[
                              SizedBox(height: 16.h),
                              AppErrorBox(message: _errorMessage!),
                            ],
                            SizedBox(height: 24.h),
                            AppButton(
                              label: 'Save changes',
                              isLoading: _isSaving,
                              onPressed: _isSaving ? null : _handleSave,
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditProfileHeader extends StatelessWidget {
  const _EditProfileHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 12.h),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12.r),
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(12.r),
                child: SizedBox(
                  width: 40.w,
                  height: 40.h,
                  child: Icon(
                    AppIconly.arrowBack,
                    color: AppColors.secondary,
                    size: 20.sp,
                  ),
                ),
              ),
            ),
          ),
          Text(
            'Edit profile',
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontSize: 17.sp,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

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

class _AvatarCard extends StatelessWidget {
  const _AvatarCard({
    required this.name,
    required this.avatarUrl,
    required this.doctorDisplayId,
    required this.isUploading,
    this.onTap,
  });

  final String name;
  final String? avatarUrl;
  final String? doctorDisplayId;
  final bool isUploading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: onTap,
            child: Stack(
              children: [
                DoctorAvatar(
                  name: name,
                  imageUrl: avatarUrl,
                  size: 88.sp,
                  backgroundColor: AppColors.primary,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.primary,
                    child: isUploading
                        ? SizedBox(
                            width: 14.w,
                            height: 14.h,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.textOnPrimary,
                            ),
                          )
                        : Icon(
                            Icons.camera_alt_rounded,
                            size: 16.sp,
                            color: AppColors.textOnPrimary,
                          ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            name,
            style: AppTextStyles.bodyLarge.copyWith(
              color: AppColors.secondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (doctorDisplayId != null) ...[
            SizedBox(height: 4.h),
            Text(
              'ID $doctorDisplayId',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
          SizedBox(height: 8.h),
          Text(
            'Tap photo to update',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

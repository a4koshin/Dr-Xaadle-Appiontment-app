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
import '../../state/health_profile_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../widgets/app_text_field.dart';
import 'patient_formatters.dart';
import 'widgets/doctor_avatar.dart';
import 'widgets/patient_profile_menu_tile.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

const _genderOptions = ['Male', 'Female', 'Other'];

class PersonalInformationScreen extends StatefulWidget {
  const PersonalInformationScreen({super.key});

  @override
  State<PersonalInformationScreen> createState() =>
      _PersonalInformationScreenState();
}

class _PersonalInformationScreenState extends State<PersonalInformationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _ageController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  String? _avatarUrl;
  String? _gender;
  String? _patientDisplayId;
  bool _isUploadingAvatar = false;
  bool _isSaving = false;
  String? _errorMessage;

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
    _ageController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final authProvider = context.read<AuthProvider>();
    final healthProvider = context.read<HealthProfileProvider>();

    if (authProvider.currentUser == null) {
      await authProvider.loadCurrentUser();
    }
    await healthProvider.loadMyProfile();

    if (!mounted) {
      return;
    }

    final user = authProvider.currentUser;
    if (user == null) {
      return;
    }

    _fullNameController.text = user.fullName;
    _phoneController.text = phoneLocalPart(user.phone);
    _emailController.text = user.email ?? '';
    _avatarUrl = user.displayAvatarUrl;
    _patientDisplayId = formatPatientDisplayId(user.id);
    _gender = healthProvider.healthProfile?.gender;

    final age = healthProvider.healthProfile?.age;
    if (age != null) {
      _ageController.text = age.toString();
    }

    setState(() {});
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

      final authProvider = context.read<AuthProvider>();
      final user = authProvider.currentUser;
      if (user != null) {
        await authProvider.updateProfile(
          fullName: _fullNameController.text.trim().isNotEmpty
              ? _fullNameController.text.trim()
              : user.fullName,
          phone: normalizePhoneNumber(_phoneController.text.trim()).isNotEmpty
              ? normalizePhoneNumber(_phoneController.text.trim())
              : user.phone,
          email: _emailController.text.trim().isEmpty
              ? user.email
              : _emailController.text.trim(),
          avatarUrl: url,
        );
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
    final healthProvider = context.read<HealthProfileProvider>();

    final normalizedPhone = normalizePhoneNumber(_phoneController.text.trim());
    final email = _emailController.text.trim();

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

    int? age;
    final ageText = _ageController.text.trim();
    if (ageText.isNotEmpty) {
      age = int.tryParse(ageText);
      if (age == null || age < 1 || age > 120) {
        if (!mounted) {
          return;
        }
        setState(() {
          _isSaving = false;
          _errorMessage = 'Enter a valid age between 1 and 120.';
        });
        return;
      }
    }

    final healthSuccess = await healthProvider.savePersonalDetails(
      age: age,
      gender: _gender,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _isSaving = false;
      if (!healthSuccess) {
        _errorMessage = healthProvider.errorMessage;
        return;
      }
    });

    if (healthSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Personal information updated.')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isLoading = authProvider.isLoading && authProvider.currentUser == null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _PersonalInfoHeader(),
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
                              name: authProvider.currentUser?.fullName ?? 'You',
                              avatarUrl: _avatarUrl,
                              patientDisplayId: _patientDisplayId,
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
                                    hint: 'Your full name',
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
                                    0.h,
                                  ),
                                  child: AppTextField(
                                    controller: _ageController,
                                    label: 'Age',
                                    hint: 'e.g. 28',
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.next,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(3),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    16.w,
                                    16.h,
                                    16.w,
                                    16.h,
                                  ),
                                  child: _GenderSelector(
                                    value: _gender,
                                    onChanged: (value) {
                                      setState(() => _gender = value);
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
                                    textInputAction: TextInputAction.done,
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

class _PersonalInfoHeader extends StatelessWidget {
  const _PersonalInfoHeader();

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
            'Personal information',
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
    required this.patientDisplayId,
    required this.isUploading,
    this.onTap,
  });

  final String name;
  final String? avatarUrl;
  final String? patientDisplayId;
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
          if (patientDisplayId != null) ...[
            SizedBox(height: 4.h),
            Text(
              'ID $patientDisplayId',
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

class _GenderSelector extends StatelessWidget {
  const _GenderSelector({
    required this.value,
    required this.onChanged,
  });

  final String? value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Gender', style: AppTextStyles.label),
        SizedBox(height: 8.h),
        Row(
          children: _genderOptions.map((option) {
            final isSelected = value == option;
            return Expanded(
              child: GestureDetector(
                onTap: () => onChanged(option),
                child: Container(
                  margin: EdgeInsets.only(
                    right: option == _genderOptions.last ? 0 : 8.w,
                  ),
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.fieldFill,
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                  ),
                  child: Text(
                    option,
                    style: AppTextStyles.label.copyWith(
                      fontSize: 13.sp,
                      color: isSelected
                          ? AppColors.textOnPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

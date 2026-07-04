import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../services/upload_service.dart';
import '../../state/auth_provider.dart';
import '../../state/health_profile_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/app_text_field.dart';
import 'patient_formatters.dart';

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
    _avatarUrl = user.avatarUrl;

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

    final healthSuccess = await healthProvider.savePersonalDetails(age: age);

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
      backgroundColor: AppColors.surfaceVariant,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _PersonalInfoHeader(),
            Expanded(
              child: isLoading
                  ? const AppLoadingSpinner(message: 'Loading profile...')
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: GestureDetector(
                                onTap: _isUploadingAvatar ? null : _pickAvatar,
                                child: Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(48),
                                      child: _avatarUrl != null &&
                                              _avatarUrl!.isNotEmpty
                                          ? AppNetworkImage(
                                              imageUrl: _avatarUrl!,
                                              width: 96,
                                              height: 96,
                                              fit: BoxFit.cover,
                                            )
                                          : Container(
                                              width: 96,
                                              height: 96,
                                              color: AppColors.fieldFill,
                                              child: const Icon(
                                                Icons.person_rounded,
                                                size: 44,
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: CircleAvatar(
                                        radius: 16,
                                        backgroundColor: AppColors.primary,
                                        child: _isUploadingAvatar
                                            ? const SizedBox(
                                                width: 14,
                                                height: 14,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color:
                                                      AppColors.textOnPrimary,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.camera_alt_rounded,
                                                size: 16,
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
                                'Tap to change photo',
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Update your name, age, and contact details.',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 20),
                            AppTextField(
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
                            const SizedBox(height: 16),
                            AppTextField(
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
                            const SizedBox(height: 16),
                            Text(
                              'Phone number',
                              style: AppTextStyles.label,
                            ),
                            const SizedBox(height: 6),
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    AppIconly.phone,
                                    size: 18,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '+252',
                                    style: AppTextStyles.label.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _phoneController,
                                      keyboardType: TextInputType.phone,
                                      textInputAction: TextInputAction.next,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      style: AppTextStyles.body,
                                      decoration: const InputDecoration(
                                        hintText: '618 555 0142',
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                      ),
                                      validator: (value) {
                                        final normalized = normalizePhoneNumber(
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
                            const SizedBox(height: 16),
                            AppTextField(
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
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 16),
                              AppErrorBox(message: _errorMessage!),
                            ],
                            const SizedBox(height: 24),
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
            'Personal information',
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

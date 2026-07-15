import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/auth_provider.dart';
import '../../state/health_profile_provider.dart';
import '../../widgets/app_error_box.dart';
import '../patient/patient_formatters.dart';
import 'widgets/auth_pill_button.dart';
import 'widgets/auth_pill_text_field.dart';
import 'widgets/auth_split_scaffold.dart';
import '../../../router/app_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

const _genderOptions = ['Male', 'Female', 'Other'];

class CompleteRegistrationScreen extends StatefulWidget {
  const CompleteRegistrationScreen({
    super.key,
    required this.phone,
    required this.phoneVerificationToken,
  });

  final String phone;
  final String phoneVerificationToken;

  @override
  State<CompleteRegistrationScreen> createState() =>
      _CompleteRegistrationScreenState();
}

class _CompleteRegistrationScreenState extends State<CompleteRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _gender;
  String? _genderError;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final authProvider = context.read<AuthProvider>();
    authProvider.clearError();

    setState(() {
      _genderError = _gender == null ? 'Please select your gender' : null;
    });

    if (!_formKey.currentState!.validate() || _gender == null) {
      return;
    }

    final success = await authProvider.register(
      phoneVerificationToken: widget.phoneVerificationToken,
      fullName: _fullNameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!success || !mounted) {
      return;
    }

    final user = authProvider.currentUser;
    if (user == null) {
      return;
    }

    await context.read<HealthProfileProvider>().savePersonalDetails(
          age: null,
          gender: _gender,
        );

    if (!mounted) {
      return;
    }

    AppRouter.goHomeForRole(context, user.role);
  }

  @override
  Widget build(BuildContext context) {
    return AuthSplitScaffold(
      title: 'Your details',
      subtitle:
          '${formatDisplayPhone(widget.phone)} verified. Complete your profile to finish.',
      alternateActionLabel: 'Sign in',
      onAlternateAction: () => AppRouter.goLogin(context),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthPillTextField(
              controller: _fullNameController,
              hint: 'Full name',
              icon: AppIconly.person,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              validator: (value) {
                if (value == null || value.trim().length < 2) {
                  return 'Enter your full name';
                }
                return null;
              },
            ),
            SizedBox(height: 14.h),
            Text('Gender', style: AppTextStyles.label),
            SizedBox(height: 8.h),
            Row(
              children: _genderOptions.map((option) {
                final isSelected = _gender == option;
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _gender = option;
                        _genderError = null;
                      });
                    },
                    child: Container(
                      margin: EdgeInsets.only(
                        right: option == _genderOptions.last ? 0 : 8,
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
            if (_genderError != null) ...[
              SizedBox(height: 6.h),
              Text(
                _genderError!,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.error,
                  fontSize: 12.sp,
                ),
              ),
            ],
            SizedBox(height: 14.h),
            AuthPillTextField(
              controller: _emailController,
              hint: 'Email',
              icon: AppIconly.message,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Email is required';
                }
                if (!value.contains('@')) {
                  return 'Enter a valid email';
                }
                return null;
              },
            ),
            SizedBox(height: 14.h),
            AuthPillTextField(
              controller: _passwordController,
              hint: 'Password',
              icon: AppIconly.shield,
              obscureText: true,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              validator: (value) {
                if (value == null || value.length < 8) {
                  return 'Password must be at least 8 characters';
                }
                if (!value.contains(RegExp(r'[A-Z]'))) {
                  return 'Password must include an uppercase letter';
                }
                if (!value.contains(RegExp(r'[0-9]'))) {
                  return 'Password must include a number';
                }
                return null;
              },
            ),
            SizedBox(height: 14.h),
            AuthPillTextField(
              controller: _confirmPasswordController,
              hint: 'Confirm password',
              icon: AppIconly.shield,
              obscureText: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _handleSave(),
              autofillHints: const [AutofillHints.newPassword],
              validator: (value) {
                if (value != _passwordController.text) {
                  return 'Passwords do not match';
                }
                return null;
              },
            ),
            SizedBox(height: 20.h),
            Consumer<AuthProvider>(
              builder: (context, authProvider, child) {
                if (authProvider.errorMessage != null) {
                  return Padding(
                    padding: EdgeInsets.only(bottom: 16.h),
                    child: AppErrorBox(
                      message: authProvider.errorMessage!,
                      onDismiss: authProvider.clearError,
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
            Consumer<AuthProvider>(
              builder: (context, authProvider, child) {
                return AuthPillButton(
                  label: 'Save',
                  isLoading: authProvider.isLoading,
                  onPressed:
                      authProvider.isLoading ? null : _handleSave,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

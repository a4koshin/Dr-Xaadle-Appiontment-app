import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/authController.dart';
import '../../app/theme/appColors.dart';
import '../../widgets/authFieldDecoration.dart';
import '../../app/theme/appIcons.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  final AuthController _authController = Get.find<AuthController>();
  late final String _email;

  @override
  void initState() {
    super.initState();
    _email = (Get.arguments as String?) ?? '';
  }

  @override
  void dispose() {
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      _authController.resetPassword(
        email: _email,
        code: _codeController.text.trim(),
        newPassword: _passwordController.text.trim(),
      );
    }
  }

  Widget _visibilityToggle({
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return IconButton(
      onPressed: onToggle,
      icon: Icon(
        obscure ? AppIcons.eyeOff : AppIcons.eye,
        color: AppColors.textHint,
        size: 22,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                authBackButton(onTap: () => Get.back()),
                const SizedBox(height: 32),
                Text('Reset Password', style: authTitleStyle),
                const SizedBox(height: 8),
                RichText(
                  text: TextSpan(
                    style: authSubtitleStyle,
                    children: [
                      const TextSpan(text: 'We sent a 6-digit code to '),
                      TextSpan(
                        text: _email.isNotEmpty ? _email : 'your email',
                        style: authSubtitleStyle.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.dark,
                        ),
                      ),
                      const TextSpan(text: '. Enter it below with your new password.'),
                    ],
                  ),
                ),
                const SizedBox(height: 36),
                authFieldLabel('Reset Code'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.dark,
                    letterSpacing: 8,
                  ),
                  textAlign: TextAlign.center,
                  decoration: authFieldDecoration('000000'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Reset code is required';
                    }
                    if (value.length < 6) {
                      return 'Enter the full 6-digit code';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                authFieldLabel('New Password'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  style: GoogleFonts.inter(fontSize: 15, color: AppColors.dark),
                  decoration: authFieldDecoration('Create a password').copyWith(
                    suffixIcon: _visibilityToggle(
                      obscure: _obscurePassword,
                      onToggle: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'New password is required';
                    }
                    if (value.length < 8) {
                      return 'Password must be at least 8 characters';
                    }
                    if (!value.contains(RegExp(r'[A-Z]'))) {
                      return 'Must contain at least one uppercase letter';
                    }
                    if (!value.contains(RegExp(r'[0-9]'))) {
                      return 'Must contain at least one number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                authFieldLabel('Confirm Password'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _confirmController,
                  obscureText: _obscureConfirm,
                  style: GoogleFonts.inter(fontSize: 15, color: AppColors.dark),
                  decoration: authFieldDecoration('Confirm your password')
                      .copyWith(
                    suffixIcon: _visibilityToggle(
                      obscure: _obscureConfirm,
                      onToggle: () {
                        setState(() => _obscureConfirm = !_obscureConfirm);
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please confirm your password';
                    }
                    if (value != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 28),
                Obx(() {
                  if (_authController.errorMessage.value.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return authErrorBanner(_authController.errorMessage.value);
                }),
                Obx(
                  () => authPrimaryButton(
                    isLoading: _authController.isLoading.value,
                    onPressed: _submit,
                    label: 'Reset Password',
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Didn't receive the code? ",
                        style: authSubtitleStyle.copyWith(fontSize: 14),
                      ),
                      GestureDetector(
                        onTap: () {
                          _authController.errorMessage.value = '';
                          _authController.forgotPassword(_email);
                        },
                        child: Text(
                          'Resend',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

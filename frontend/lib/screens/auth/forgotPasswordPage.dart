import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/authController.dart';
import '../../app/theme/appColors.dart';
import '../../widgets/authFieldDecoration.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final AuthController _authController = Get.find<AuthController>();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      _authController.forgotPassword(_emailController.text.trim());
    }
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
                Text('Forgot Password?', style: authTitleStyle),
                const SizedBox(height: 8),
                Text(
                  'Enter your email address and we\'ll send you a 6-digit reset code.',
                  style: authSubtitleStyle,
                ),
                const SizedBox(height: 36),
                authFieldLabel('Email'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    color: AppColors.dark,
                  ),
                  decoration: authFieldDecoration('your@email.com'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Email is required';
                    }
                    if (!GetUtils.isEmail(value)) {
                      return 'Enter a valid email address';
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
                    label: 'Send Reset Code',
                  ),
                ),
                const SizedBox(height: 32),
                authFooterLink(
                  prompt: 'Remember your password? ',
                  action: 'Sign In',
                  onTap: () => Get.back(),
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

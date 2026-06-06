import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/authController.dart';
import '../../app/theme/appColors.dart';
import '../../widgets/logoutDialog.dart';
import '../../widgets/authFieldDecoration.dart';
import '../../widgets/glassBottomNavShell.dart';
import '../../app/routes/appRoutes.dart';
import '../../app/theme/appIcons.dart';

class PatientProfilePage extends StatefulWidget {
  const PatientProfilePage({super.key});

  @override
  State<PatientProfilePage> createState() => _PatientProfilePageState();
}

class _PatientProfilePageState extends State<PatientProfilePage> {
  final AuthController authController = Get.find<AuthController>();
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    if (authController.user.value == null) {
      authController.getMe();
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  bool _isPlaceholderPhone(String phone) => phone.startsWith('google_');

  String _displayPhone(String phone) =>
      _isPlaceholderPhone(phone) ? 'Not set' : phone;

  void _enterEditMode() {
    final user = authController.user.value;
    if (user == null) return;

    _fullNameController.text = user.fullName;
    _phoneController.text =
        _isPlaceholderPhone(user.phone) ? '' : user.phone;
    _emailController.text = user.email ?? '';
    authController.errorMessage.value = '';
    setState(() => _isEditing = true);
  }

  void _saveProfile() {
    if (!_formKey.currentState!.validate()) return;

    authController
        .updateProfile(
          fullName: _fullNameController.text.trim(),
          phone: _phoneController.text.trim(),
          email: _emailController.text.trim().isEmpty
              ? null
              : _emailController.text.trim(),
        )
        .then((success) {
      if (!success || !mounted) return;
      setState(() => _isEditing = false);
      Get.snackbar(
        'Success',
        'Profile updated successfully.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.primary,
        colorText: AppColors.white,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'My Profile',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
      ),
      body: Obx(() {
        final user = authController.user.value;
        if (user == null) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                color: AppColors.white,
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.3),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          user.fullName.isNotEmpty
                              ? user.fullName[0].toUpperCase()
                              : 'P',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      user.fullName,
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Patient',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              Container(
                width: double.infinity,
                color: AppColors.white,
                padding: const EdgeInsets.all(20),
                child: _isEditing
                    ? _buildEditForm()
                    : _buildProfileView(user),
              ),

              const SizedBox(height: 12),

              Container(
                width: double.infinity,
                color: AppColors.white,
                child: Column(
                  children: [
                    _buildMenuItem(
                      icon: AppIcons.history,
                      label: 'History',
                      onTap: () => Get.toNamed(AppRoutes.patientHistory),
                    ),
                    _buildMenuDivider(),
                    _buildMenuItem(
                      icon: AppIcons.heart,
                      label: 'Health Profile',
                      onTap: () => Get.toNamed(AppRoutes.healthProfile),
                    ),
                    _buildMenuDivider(),
                    _buildMenuItem(
                      icon: AppIcons.lock,
                      label: 'Change Password',
                      onTap: () => Get.toNamed(AppRoutes.changePassword),
                    ),
                    _buildMenuDivider(),
                    _buildMenuItem(
                      icon: AppIcons.help,
                      label: 'Help & Support',
                      onTap: () => Get.toNamed(AppRoutes.helpSupport),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              Container(
                width: double.infinity,
                color: AppColors.white,
                child: _buildMenuItem(
                  icon: AppIcons.logout,
                  label: 'Logout',
                  iconColor: AppColors.error,
                  labelColor: AppColors.error,
                  showArrow: false,
                  onTap: () => showLogoutDialog(authController),
                ),
              ),

              SizedBox(
                height: GlassBottomNavShell.scrollBottomClearance(context),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildProfileView(dynamic user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Personal Information',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
            GestureDetector(
              onTap: _enterEditMode,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(
                      AppIcons.edit,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Edit',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildInfoRow(
          icon: AppIcons.profile,
          label: 'Full Name',
          value: user.fullName,
        ),
        const Divider(color: AppColors.border, height: 24),
        _buildInfoRow(
          icon: AppIcons.phoneOutline,
          label: 'Phone',
          value: _displayPhone(user.phone),
        ),
        const Divider(color: AppColors.border, height: 24),
        _buildInfoRow(
          icon: AppIcons.email,
          label: 'Email',
          value: user.email?.isNotEmpty == true ? user.email! : 'Not set',
        ),
      ],
    );
  }

  Widget _buildEditForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Edit Profile',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
              GestureDetector(
                onTap: () {
                  authController.errorMessage.value = '';
                  setState(() => _isEditing = false);
                },
                child: Text(
                  'Cancel',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          authFieldLabel('Full Name'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _fullNameController,
            textCapitalization: TextCapitalization.words,
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
            decoration: authFieldDecoration('John Doe'),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Full name is required';
              }
              if (value.trim().length < 2) {
                return 'Name must be at least 2 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          authFieldLabel('Phone Number'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
            decoration: authFieldDecoration('+252 61 234 5678'),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Phone number is required';
              }
              if (value.trim().length < 8) {
                return 'Phone must be at least 8 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          authFieldLabel('Email'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
            decoration: authFieldDecoration('your@email.com'),
            validator: (value) {
              if (value != null &&
                  value.isNotEmpty &&
                  !GetUtils.isEmail(value.trim())) {
                return 'Enter a valid email address';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          Obx(() {
            final err = authController.errorMessage.value;
            if (err.isEmpty) return const SizedBox.shrink();
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                err,
                style: GoogleFonts.inter(fontSize: 13, color: AppColors.error),
              ),
            );
          }),
          Obx(
            () => ElevatedButton(
              onPressed: authController.isUpdatingProfile.value
                  ? null
                  : _saveProfile,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                disabledBackgroundColor: AppColors.primary.withOpacity(0.5),
              ),
              child: authController.isUpdatingProfile.value
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.white,
                      ),
                    )
                  : Text(
                      'Save Changes',
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: AppColors.textHint,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.dark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? iconColor,
    Color? labelColor,
    bool showArrow = true,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: (iconColor ?? AppColors.dark).withOpacity(0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor ?? AppColors.dark, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: labelColor ?? AppColors.dark,
                ),
              ),
            ),
            if (showArrow)
              const Icon(
                AppIcons.forward,
                size: 14,
                color: AppColors.textHint,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Divider(color: AppColors.border, height: 1),
    );
  }
}

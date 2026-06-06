import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../controllers/authController.dart';
import '../../widgets/logoutDialog.dart';
import '../../controllers/doctorController.dart';
import '../../app/theme/appColors.dart';
import '../../app/routes/appRoutes.dart';
import '../../controllers/navigationController.dart';
import '../../widgets/doctorBottomNav.dart';
import '../../app/theme/appIcons.dart';

class DoctorProfileEditPage extends StatefulWidget {
  const DoctorProfileEditPage({super.key});

  @override
  State<DoctorProfileEditPage> createState() => _DoctorProfileEditPageState();
}

class _DoctorProfileEditPageState extends State<DoctorProfileEditPage> {
  final AuthController _authController = Get.find<AuthController>();
  final DoctorController _doctorController = Get.find<DoctorController>();

  final _bioController = TextEditingController();
  final _specializationController = TextEditingController();
  final _experienceController = TextEditingController();
  final _feeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _doctorController.fetchDoctorProfile();
  }

  void _enterEditMode() {
    final profile = _doctorController.doctorProfile.value?.doctorProfile;
    if (profile != null) {
      _bioController.text = profile.bio ?? '';
      _specializationController.text = profile.specialization;
      _experienceController.text = profile.experienceYears.toString();
      _feeController.text = profile.consultationFee.toStringAsFixed(2);
    }
    setState(() => _isEditing = true);
  }

  void _showAvatarPicker() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Update Profile Photo',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(AppIcons.gallery),
              title: Text(
                'Choose from Gallery',
                style: GoogleFonts.inter(fontSize: 15),
              ),
              onTap: () {
                Get.back();
                _pickAvatar(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(AppIcons.camera),
              title: Text(
                'Take Photo',
                style: GoogleFonts.inter(fontSize: 15),
              ),
              onTap: () {
                Get.back();
                _pickAvatar(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
      backgroundColor: Colors.transparent,
    );
  }

  Future<void> _pickAvatar(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (picked == null) return;
    await _doctorController.uploadAvatar(picked.path);
  }

  Widget _buildAvatar({
    required String? avatarUrl,
    required String? fullName,
  }) {
    return Obx(() {
      final uploading = _doctorController.isUploadingAvatar.value;

      return GestureDetector(
        onTap: uploading ? null : _showAvatarPicker,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary.withOpacity(0.3),
                  width: 2,
                ),
              ),
              child: ClipOval(
                child: avatarUrl != null && avatarUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: avatarUrl,
                        fit: BoxFit.cover,
                        width: 96,
                        height: 96,
                        placeholder: (_, __) => const Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        errorWidget: (_, __, ___) => _avatarFallback(fullName),
                      )
                    : _avatarFallback(fullName),
              ),
            ),
            if (uploading)
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.35),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.white,
                    ),
                  ),
                ),
              ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white, width: 2),
                ),
                child: const Icon(
                  AppIcons.camera,
                  color: AppColors.white,
                  size: 14,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _avatarFallback(String? fullName) {
    return Center(
      child: Text(
        fullName?.isNotEmpty == true ? fullName![0].toUpperCase() : 'D',
        style: GoogleFonts.spaceGrotesk(
          fontSize: 36,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }

  void _saveProfile() {
    if (_formKey.currentState!.validate()) {
      _doctorController.updateProfile({
        if (_bioController.text.isNotEmpty) 'bio': _bioController.text.trim(),
        if (_specializationController.text.isNotEmpty)
          'specialization': _specializationController.text.trim(),
        if (_experienceController.text.isNotEmpty)
          'experienceYears': int.tryParse(_experienceController.text),
        if (_feeController.text.isNotEmpty)
          'consultationFee': double.tryParse(_feeController.text),
      }).then((success) {
        if (success && mounted) setState(() => _isEditing = false);
      });
    }
  }

  @override
  void dispose() {
    _bioController.dispose();
    _specializationController.dispose();
    _experienceController.dispose();
    _feeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: GestureDetector(
          onTap: () {
            if (Navigator.of(context).canPop()) {
              Get.back();
            } else {
              Get.find<NavigationController>().doctorTabIndex.value = 0;
            }
          },
          child: const Icon(
            AppIcons.back,
            color: AppColors.dark,
            size: 20,
          ),
        ),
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
        final user = _authController.user.value;
        final profile = _doctorController.doctorProfile.value?.doctorProfile;

        return SingleChildScrollView(
          child: Column(
            children: [
              // Profile header
              Container(
                width: double.infinity,
                color: AppColors.white,
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    _buildAvatar(
                      avatarUrl: profile?.avatarUrl,
                      fullName: user?.fullName,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap photo to update',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.textHint,
                      ),
                    ),

                    const SizedBox(height: 16),

                    Text(
                      'Dr. ${user?.fullName ?? ''}',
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
                        profile?.specialization ?? 'Doctor',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildStat(
                          profile?.rating.toStringAsFixed(1) ?? '0.0',
                          'Rating',
                          AppIcons.starBold,
                          const Color(0xFFF5A623),
                        ),
                        _buildStatDivider(),
                        _buildStat(
                          '${profile?.experienceYears ?? 0}+',
                          'Years',
                          AppIcons.work,
                          AppColors.primary,
                        ),
                        _buildStatDivider(),
                        _buildStat(
                          '\$${profile?.consultationFee.toStringAsFixed(0) ?? '5'}',
                          'Fee',
                          AppIcons.money,
                          AppColors.dark,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // About / Edit section
              Container(
                width: double.infinity,
                color: AppColors.white,
                padding: const EdgeInsets.all(20),
                child: _isEditing
                    ? _buildEditForm()
                    : _buildProfileView(profile),
              ),

              const SizedBox(height: 12),

              // Menu items
              Container(
                width: double.infinity,
                color: AppColors.white,
                child: Column(
                  children: [
                    _buildMenuItem(
                      icon: AppIcons.people,
                      label: 'My Patients',
                      onTap: () => Get.toNamed(AppRoutes.doctorPatients),
                    ),
                    _buildMenuDivider(),
                    _buildMenuItem(
                      icon: AppIcons.medical,
                      label: 'Manage Services',
                      onTap: () => Get.toNamed(AppRoutes.doctorServices),
                    ),
                    _buildMenuDivider(),
                    _buildMenuItem(
                      icon: AppIcons.calendar,
                      label: 'My Schedule',
                      onTap: () => Get.toNamed(AppRoutes.doctorSchedule),
                    ),
                    _buildMenuDivider(),
                    _buildMenuItem(
                      icon: AppIcons.refresh,
                      label: 'Renewal Requests',
                      onTap: () => Get.toNamed(AppRoutes.renewalRequests),
                    ),
                    _buildMenuDivider(),
                    _buildMenuItem(
                      icon: AppIcons.lock,
                      label: 'Change Password',
                      onTap: () => Get.toNamed(AppRoutes.changePassword),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Logout
              Container(
                width: double.infinity,
                color: AppColors.white,
                child: _buildMenuItem(
                  icon: AppIcons.logout,
                  label: 'Logout',
                  iconColor: AppColors.error,
                  labelColor: AppColors.error,
                  showArrow: false,
                  onTap: () => showLogoutDialog(_authController),
                ),
              ),

              SizedBox(
                height: DoctorBottomNav.scrollBottomClearance(context),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildProfileView(dynamic profile) {
    final bio = profile?.bio ?? '';
    final specialization = profile?.specialization ?? '';
    final experience = profile?.experienceYears ?? 0;
    final fee = profile?.consultationFee ?? 5.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'About',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
            GestureDetector(
              onTap: _enterEditMode,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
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
        // Bio
        if (bio.isNotEmpty)
          Text(
            bio,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.55,
            ),
          )
        else
          Text(
            'No bio added yet. Tap Edit to add one.',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.textHint,
              fontStyle: FontStyle.italic,
            ),
          ),
        const SizedBox(height: 20),
        const Divider(color: AppColors.border, height: 1),
        _buildInfoRow(AppIcons.medical, 'Specialization',
            specialization.isNotEmpty ? specialization : '—'),
        const Divider(color: AppColors.border, height: 1),
        _buildInfoRow(AppIcons.work, 'Experience',
            '$experience years'),
        const Divider(color: AppColors.border, height: 1),
        _buildInfoRow(AppIcons.money, 'Consultation Fee',
            '\$${fee.toStringAsFixed(2)}'),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textHint),
          const SizedBox(width: 12),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.dark,
            ),
          ),
        ],
      ),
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
                onTap: () => setState(() => _isEditing = false),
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

          _buildLabel('Specialization'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _specializationController,
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
            decoration: const InputDecoration(
              hintText: 'e.g. General Practitioner',
              prefixIcon: Icon(AppIcons.medical,
                  color: AppColors.textHint, size: 20),
            ),
          ),
          const SizedBox(height: 16),

          _buildLabel('Bio'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _bioController,
            maxLines: 3,
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
            decoration: const InputDecoration(
              hintText: 'Tell patients about yourself...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel('Experience (years)'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _experienceController,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.inter(
                          fontSize: 14, color: AppColors.dark),
                      decoration: const InputDecoration(
                        hintText: '0',
                        prefixIcon: Icon(AppIcons.work,
                            color: AppColors.textHint, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel('Fee (\$)'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _feeController,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.inter(
                          fontSize: 14, color: AppColors.dark),
                      decoration: const InputDecoration(
                        hintText: '5.00',
                        prefixIcon: Icon(AppIcons.money,
                            color: AppColors.textHint, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Obx(() {
            final err = _doctorController.errorMessage.value;
            if (err.isEmpty) return const SizedBox.shrink();
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(err,
                  style: GoogleFonts.inter(
                      fontSize: 13, color: AppColors.error)),
            );
          }),

          Obx(
            () => ElevatedButton(
              onPressed:
                  _doctorController.isUpdating.value ? null : _saveProfile,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                disabledBackgroundColor:
                    AppColors.primary.withOpacity(0.5),
              ),
              child: _doctorController.isUpdating.value
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: AppColors.white),
                    )
                  : Text(
                      'Save Changes',
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String value, String label, IconData icon, Color color) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.dark,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatDivider() {
    return Container(width: 1, height: 44, color: AppColors.border);
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.dark,
      ),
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

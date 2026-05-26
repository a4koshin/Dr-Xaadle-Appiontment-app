import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/authController.dart';
import '../../controllers/doctorController.dart';
import '../../app/theme/appColors.dart';
import '../../app/routes/appRoutes.dart';
import '../../widgets/doctorBottomNav.dart';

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

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  void _loadProfile() {
    final profile = _doctorController.doctorProfile.value?.doctorProfile;
    if (profile != null) {
      _bioController.text = profile.bio ?? '';
      _specializationController.text = profile.specialization;
      _experienceController.text = profile.experienceYears.toString();
      _feeController.text = profile.consultationFee.toStringAsFixed(2);
    }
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
          onTap: () => Get.back(),
          child: const Icon(
            Icons.arrow_back_ios_rounded,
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
                          user?.fullName.isNotEmpty == true
                              ? user!.fullName[0].toUpperCase()
                              : 'D',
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
                          Icons.star_rounded,
                          const Color(0xFFF5A623),
                        ),
                        _buildStatDivider(),
                        _buildStat(
                          '${profile?.experienceYears ?? 0}+',
                          'Years',
                          Icons.work_outline_rounded,
                          AppColors.primary,
                        ),
                        _buildStatDivider(),
                        _buildStat(
                          '\$${profile?.consultationFee.toStringAsFixed(0) ?? '5'}',
                          'Fee',
                          Icons.attach_money_rounded,
                          AppColors.dark,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Edit form
              Container(
                width: double.infinity,
                color: AppColors.white,
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Edit Profile',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                      ),

                      const SizedBox(height: 20),

                      _buildLabel('Specialization'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _specializationController,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: AppColors.dark,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'e.g. General Practitioner',
                          prefixIcon: Icon(
                            Icons.medical_services_outlined,
                            color: AppColors.textHint,
                            size: 20,
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      _buildLabel('Bio'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _bioController,
                        maxLines: 3,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: AppColors.dark,
                        ),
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
                                    fontSize: 14,
                                    color: AppColors.dark,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: '0',
                                    prefixIcon: Icon(
                                      Icons.work_outline_rounded,
                                      color: AppColors.textHint,
                                      size: 20,
                                    ),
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
                                _buildLabel('Consultation Fee (\$)'),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _feeController,
                                  keyboardType: TextInputType.number,
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: AppColors.dark,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: '5.00',
                                    prefixIcon: Icon(
                                      Icons.attach_money_rounded,
                                      color: AppColors.textHint,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Save button
                      Obx(
                        () => ElevatedButton(
                          onPressed: _doctorController.isUpdating.value
                              ? null
                              : _saveProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.white,
                            minimumSize: const Size.fromHeight(54),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            disabledBackgroundColor: AppColors.primary
                                .withOpacity(0.5),
                          ),
                          child: _doctorController.isUpdating.value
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
                ),
              ),

              const SizedBox(height: 12),

              // Menu items
              Container(
                width: double.infinity,
                color: AppColors.white,
                child: Column(
                  children: [
                    _buildMenuItem(
                      icon: Icons.people_outline_rounded,
                      label: 'My Patients',
                      onTap: () => Get.toNamed(AppRoutes.doctorPatients),
                    ),
                    _buildMenuDivider(),
                    _buildMenuItem(
                      icon: Icons.medical_services_outlined,
                      label: 'Manage Services',
                      onTap: () => Get.toNamed(AppRoutes.doctorServices),
                    ),
                    _buildMenuDivider(),
                    _buildMenuItem(
                      icon: Icons.calendar_today_outlined,
                      label: 'My Schedule',
                      onTap: () => Get.toNamed(AppRoutes.doctorSchedule),
                    ),
                    _buildMenuDivider(),
                    _buildMenuItem(
                      icon: Icons.lock_outline_rounded,
                      label: 'Change Password',
                      onTap: () {},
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
                  icon: Icons.logout_rounded,
                  label: 'Logout',
                  iconColor: AppColors.error,
                  labelColor: AppColors.error,
                  showArrow: false,
                  onTap: () {
                    Get.dialog(
                      AlertDialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        title: Text(
                          'Logout',
                          style: GoogleFonts.spaceGrotesk(
                            fontWeight: FontWeight.w700,
                            color: AppColors.dark,
                          ),
                        ),
                        content: Text(
                          'Are you sure you want to logout?',
                          style: GoogleFonts.inter(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Get.back(),
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.inter(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Get.back();
                              _authController.logout();
                            },
                            child: Text(
                              'Logout',
                              style: GoogleFonts.inter(
                                color: AppColors.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        );
      }),
      bottomNavigationBar: const DoctorBottomNav(
        currentIndex: 0,
      ), // change index per page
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
                Icons.arrow_forward_ios_rounded,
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

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: BottomNavigationBar(
        currentIndex: 3,
        onTap: (index) {
          switch (index) {
            case 0:
              Get.offAllNamed(AppRoutes.doctorHome);
              break;
            case 1:
              Get.toNamed(AppRoutes.doctorPatients);
              break;
            case 2:
              Get.toNamed(AppRoutes.doctorSchedule);
              break;
            case 3:
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline_rounded),
            activeIcon: Icon(Icons.people_rounded),
            label: 'Patients',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today_outlined),
            activeIcon: Icon(Icons.calendar_today_rounded),
            label: 'Schedule',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

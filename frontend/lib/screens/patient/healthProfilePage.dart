import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/healthProfileController.dart';
import '../../data/models/healthProfileModel.dart';
import '../../app/theme/appColors.dart';
import '../../widgets/authFieldDecoration.dart';
import '../../app/theme/appIcons.dart';

class HealthProfilePage extends StatefulWidget {
  const HealthProfilePage({super.key});

  @override
  State<HealthProfilePage> createState() => _HealthProfilePageState();
}

class _HealthProfilePageState extends State<HealthProfilePage> {
  final HealthProfileController _controller = Get.find<HealthProfileController>();
  final _formKey = GlobalKey<FormState>();
  final _ageController = TextEditingController();
  final _bloodTypeController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _conditionsController = TextEditingController();

  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    ever(_controller.profile, (_) => _maybeOpenEditForEmptyProfile());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeOpenEditForEmptyProfile();
    });
  }

  void _maybeOpenEditForEmptyProfile() {
    if (!mounted || _isEditing) return;
    final profile = _controller.profile.value;
    if (profile != null && !profile.hasData) {
      _enterEditMode();
    }
  }

  void _populateFields(HealthProfileModel profile) {
    _ageController.text = profile.age?.toString() ?? '';
    _bloodTypeController.text = profile.bloodType ?? '';
    _allergiesController.text = profile.allergies ?? '';
    _conditionsController.text = profile.chronicConditions ?? '';
  }

  void _enterEditMode() {
    final profile = _controller.profile.value ?? HealthProfileModel();
    _populateFields(profile);
    _controller.errorMessage.value = '';
    setState(() => _isEditing = true);
  }

  void _exitEditMode() {
    _controller.errorMessage.value = '';
    setState(() => _isEditing = false);
  }

  String _displayValue(String? value) =>
      value != null && value.trim().isNotEmpty ? value.trim() : 'Not set';

  @override
  void dispose() {
    _ageController.dispose();
    _bloodTypeController.dispose();
    _allergiesController.dispose();
    _conditionsController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final ok = await _controller.saveProfile(
      age: int.tryParse(_ageController.text.trim()),
      bloodType: _bloodTypeController.text.trim(),
      allergies: _allergiesController.text.trim(),
      chronicConditions: _conditionsController.text.trim(),
    );

    if (!ok || !mounted) return;

    setState(() => _isEditing = false);
    Get.snackbar(
      'Success',
      'Health profile updated successfully.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.primary,
      colorText: AppColors.white,
    );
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
          child: const Icon(AppIcons.back, color: AppColors.dark, size: 20),
        ),
        title: Text(
          'Health Profile',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
      ),
      body: Obx(() {
        if (_controller.isLoading.value && _controller.profile.value == null) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }

        final profile = _controller.profile.value ?? HealthProfileModel();

        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary.withOpacity(0.12)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      AppIcons.info,
                      size: 18,
                      color: AppColors.primary.withOpacity(0.85),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Saved to your account and shared with your doctor during consultations.',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.45,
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
                child: _isEditing ? _buildEditForm() : _buildProfileView(profile),
              ),
              const SizedBox(height: 32),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildProfileView(HealthProfileModel profile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Medical Information',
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
                    const Icon(AppIcons.edit, size: 14, color: AppColors.primary),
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
          icon: AppIcons.cake,
          label: 'Age',
          value: profile.age != null ? '${profile.age}' : 'Not set',
        ),
        const Divider(color: AppColors.border, height: 24),
        _buildInfoRow(
          icon: AppIcons.blood,
          label: 'Blood Type',
          value: _displayValue(profile.bloodType),
        ),
        const Divider(color: AppColors.border, height: 24),
        _buildInfoRow(
          icon: AppIcons.warning,
          label: 'Known Allergies',
          value: _displayValue(profile.allergies),
        ),
        const Divider(color: AppColors.border, height: 24),
        _buildInfoRow(
          icon: AppIcons.monitorHeart,
          label: 'Chronic Conditions',
          value: _displayValue(profile.chronicConditions),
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
                'Edit Health Profile',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
              if ((_controller.profile.value?.hasData ?? false))
                GestureDetector(
                  onTap: _exitEditMode,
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
          authFieldLabel('Age'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _ageController,
            keyboardType: TextInputType.number,
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
            decoration: authFieldDecoration('e.g. 32'),
          ),
          const SizedBox(height: 16),
          authFieldLabel('Blood Type'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _bloodTypeController,
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
            decoration: authFieldDecoration('e.g. O+'),
          ),
          const SizedBox(height: 16),
          authFieldLabel('Known Allergies'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _allergiesController,
            maxLines: 3,
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
            decoration: authFieldDecoration('Penicillin, peanuts...'),
          ),
          const SizedBox(height: 16),
          authFieldLabel('Chronic Conditions'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _conditionsController,
            maxLines: 3,
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
            decoration: authFieldDecoration('Diabetes, asthma...'),
          ),
          const SizedBox(height: 16),
          Obx(() {
            final err = _controller.errorMessage.value;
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
          Obx(() => ElevatedButton(
            onPressed: _controller.isSaving.value ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              disabledBackgroundColor: AppColors.primary.withOpacity(0.5),
            ),
            child: _controller.isSaving.value
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.white),
                  )
                : Text(
                    'Save Changes',
                    style: GoogleFonts.spaceGrotesk(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
          )),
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
      crossAxisAlignment: CrossAxisAlignment.start,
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
                style: GoogleFonts.inter(fontSize: 11, color: AppColors.textHint),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.dark,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

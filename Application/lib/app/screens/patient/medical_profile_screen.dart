import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/health_profile_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../widgets/app_text_field.dart';

const _bloodTypes = [
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
  'O+',
  'O-',
];

class MedicalProfileScreen extends StatefulWidget {
  const MedicalProfileScreen({super.key});

  @override
  State<MedicalProfileScreen> createState() => _MedicalProfileScreenState();
}

class _MedicalProfileScreenState extends State<MedicalProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _conditionsController = TextEditingController();

  String? _bloodType;
  List<String> _bloodTypeOptions = List.of(_bloodTypes);
  bool _isSaving = false;
  bool _isLoading = true;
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
    _weightController.dispose();
    _heightController.dispose();
    _allergiesController.dispose();
    _conditionsController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final healthProvider = context.read<HealthProfileProvider>();
    await healthProvider.loadMyProfile();

    if (!mounted) {
      return;
    }

    final health = healthProvider.healthProfile;
    final storedBloodType = health?.bloodType;
    if (storedBloodType != null && storedBloodType.isNotEmpty) {
      _bloodType = storedBloodType;
      if (!_bloodTypeOptions.contains(storedBloodType)) {
        _bloodTypeOptions = [storedBloodType, ..._bloodTypes];
      }
    }
    _allergiesController.text = health?.allergies ?? '';
    _conditionsController.text = health?.chronicConditions ?? '';
    _weightController.text = health?.weight ?? '';
    _heightController.text = health?.height ?? '';

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final healthProvider = context.read<HealthProfileProvider>();
    final success = await healthProvider.saveMedicalDetails(
      bloodType: _bloodType,
      weight: _weightController.text,
      height: _heightController.text,
      allergies: _allergiesController.text,
      chronicConditions: _conditionsController.text,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _isSaving = false;
      if (!success) {
        _errorMessage = healthProvider.errorMessage;
      }
    });

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Medical profile updated.')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceVariant,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _MedicalProfileHeader(),
            Expanded(
              child: _isLoading
                  ? const AppLoadingSpinner(message: 'Loading medical profile...')
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Keep your vitals, conditions, allergies, and blood type up to date for safer care.',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Blood type',
                              style: AppTextStyles.label,
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String?>(
                                  value: _bloodType,
                                  isExpanded: true,
                                  hint: Text(
                                    'Select blood type',
                                    style: AppTextStyles.body.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('Not set'),
                                    ),
                                    ..._bloodTypeOptions.map(
                                      (type) => DropdownMenuItem<String?>(
                                        value: type,
                                        child: Text(type),
                                      ),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    setState(() {
                                      _bloodType = value;
                                    });
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: AppTextField(
                                    controller: _weightController,
                                    label: 'Weight',
                                    hint: 'e.g. 72 kg',
                                    textInputAction: TextInputAction.next,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: AppTextField(
                                    controller: _heightController,
                                    label: 'Height',
                                    hint: 'e.g. 175 cm',
                                    textInputAction: TextInputAction.next,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              controller: _allergiesController,
                              label: 'Allergies',
                              hint: 'e.g. Penicillin, peanuts',
                              maxLines: 3,
                              textInputAction: TextInputAction.newline,
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              controller: _conditionsController,
                              label: 'Chronic conditions',
                              hint: 'e.g. Type 2 diabetes, asthma',
                              maxLines: 3,
                              textInputAction: TextInputAction.done,
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    AppIconly.info,
                                    color: AppColors.primaryDark,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'This information is shared with Dr. Xaadle during consultations to help provide safer care.',
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.primaryDark,
                                        height: 1.4,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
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

class _MedicalProfileHeader extends StatelessWidget {
  const _MedicalProfileHeader();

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
            'Medical profile',
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/user_role.dart';
import '../../state/appointment_provider.dart';
import '../../state/auth_provider.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_text_field.dart';
import '../../../router/app_router.dart';
import 'widgets/booking_flow_header.dart';

class TriageFormScreen extends StatefulWidget {
  const TriageFormScreen({super.key});

  @override
  State<TriageFormScreen> createState() => _TriageFormScreenState();
}

class _TriageFormScreenState extends State<TriageFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _symptomsController = TextEditingController();
  final _durationController = TextEditingController();
  final _notesController = TextEditingController();
  double _severity = 3;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DoctorProvider>().loadProfile();
    });
  }

  @override
  void dispose() {
    _symptomsController.dispose();
    _durationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _doctorName(DoctorProvider doctorProvider) {
    final name = doctorProvider.doctorUser?.fullName.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
    return 'Dr. Xaadle';
  }

  Future<void> _submitBooking() async {
    final appointmentProvider = context.read<AppointmentProvider>();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    appointmentProvider.setBookingDraft(
      symptoms: _symptomsController.text.trim(),
      severity: _severity.round(),
      duration: _durationController.text.trim(),
      notes: _notesController.text.trim(),
    );

    final success = await appointmentProvider.bookAppointment();
    if (!success || !mounted) {
      return;
    }

    final appointment = appointmentProvider.currentAppointment;
    if (appointment == null) {
      return;
    }

    final role = context.read<AuthProvider>().userRole ?? UserRole.patient;
    AppRouter.goAppointmentAndClearToHome(
      context,
      appointment.id,
      role,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Consumer2<AppointmentProvider, DoctorProvider>(
          builder: (context, appointmentProvider, doctorProvider, child) {
            final doctorName = _doctorName(doctorProvider);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          BookingFlowHeader(
                            doctorName: doctorName,
                            subtitle: 'About your symptoms',
                            activeStep: 3,
                          ),
                          const SizedBox(height: 24),
                          AppTextField(
                            controller: _symptomsController,
                            label: 'Symptoms',
                            hint: 'Describe what you are feeling',
                            maxLines: 4,
                            textInputAction: TextInputAction.next,
                            validator: (value) {
                              if (value == null || value.trim().length < 3) {
                                return 'Please describe your symptoms';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Severity (1–5)',
                            style: AppTextStyles.label.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    activeTrackColor: AppColors.primary,
                                    inactiveTrackColor: AppColors.border,
                                    thumbColor: AppColors.primary,
                                    overlayColor: AppColors.primary
                                        .withValues(alpha: 0.12),
                                  ),
                                  child: Slider(
                                    value: _severity,
                                    min: 1,
                                    max: 5,
                                    divisions: 4,
                                    onChanged: (value) {
                                      setState(() {
                                        _severity = value;
                                      });
                                    },
                                  ),
                                ),
                              ),
                              Text(
                                _severity.round().toString(),
                                style: AppTextStyles.heading4.copyWith(
                                  color: AppColors.secondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            controller: _durationController,
                            label: 'Duration',
                            hint: 'e.g. 3 days, 1 week',
                            textInputAction: TextInputAction.next,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'How long have you had these symptoms?';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            controller: _notesController,
                            label: 'Notes (optional)',
                            hint: 'Anything else the doctor should know',
                            maxLines: 3,
                            textInputAction: TextInputAction.done,
                          ),
                          if (appointmentProvider.errorMessage != null) ...[
                            const SizedBox(height: 20),
                            AppErrorBox(
                              message: appointmentProvider.errorMessage!,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: AppButton(
                    label: 'Book appointment →',
                    isLoading: appointmentProvider.isLoading,
                    onPressed: appointmentProvider.isLoading
                        ? null
                        : _submitBooking,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

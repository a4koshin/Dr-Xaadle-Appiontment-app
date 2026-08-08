import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/appointment_model.dart';
import '../../state/appointment_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import '../patient/widgets/doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PatientsListScreen extends StatefulWidget {
  const PatientsListScreen({super.key});

  @override
  State<PatientsListScreen> createState() => _PatientsListScreenState();
}

class _PatientsListScreenState extends State<PatientsListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppointmentProvider>().loadAllAppointments();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_PatientEntry> _buildPatientList(List<AppointmentModel> appointments) {
    final map = <String, _PatientEntry>{};

    for (final appointment in appointments) {
      final patient = appointment.patient;
      if (patient == null) {
        continue;
      }

      final existing = map[patient.id];
      if (existing == null) {
        map[patient.id] = _PatientEntry(
          patientId: patient.id,
          fullName: patient.fullName,
          phone: patient.phone,
          avatarUrl: patient.avatarUrl,
          latestAppointment: appointment,
        );
        continue;
      }

      if (appointment.scheduledAt.isAfter(
        existing.latestAppointment.scheduledAt,
      )) {
        map[patient.id] = _PatientEntry(
          patientId: patient.id,
          fullName: patient.fullName,
          phone: patient.phone,
          avatarUrl: patient.avatarUrl ?? existing.avatarUrl,
          latestAppointment: appointment,
        );
      } else if (existing.avatarUrl == null && patient.avatarUrl != null) {
        map[patient.id] = _PatientEntry(
          patientId: existing.patientId,
          fullName: existing.fullName,
          phone: existing.phone,
          avatarUrl: patient.avatarUrl,
          latestAppointment: existing.latestAppointment,
        );
      }
    }

    final result = map.values.toList();
    result.sort(
      (a, b) => b.latestAppointment.scheduledAt.compareTo(
        a.latestAppointment.scheduledAt,
      ),
    );
    return result;
  }

  List<_PatientEntry> _filterPatients(List<_PatientEntry> patients) {
    if (_searchQuery.isEmpty) {
      return patients;
    }

    final query = _searchQuery.toLowerCase();
    final filtered = <_PatientEntry>[];

    for (final patient in patients) {
      final nameMatch = patient.fullName.toLowerCase().contains(query);
      final phoneMatch = patient.phone?.toLowerCase().contains(query) ?? false;
      if (nameMatch || phoneMatch) {
        filtered.add(patient);
      }
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Patients'),
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 12.h),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search by name or phone',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.trim();
                });
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () {
                return context.read<AppointmentProvider>().loadAllAppointments();
              },
              child: Consumer<AppointmentProvider>(
                builder: (context, appointmentProvider, child) {
                  if (appointmentProvider.isLoading &&
                      appointmentProvider.appointments.isEmpty) {
                    return const AppLoadingSpinner(
                      message: 'Loading patients...',
                    );
                  }

                  final patients = _filterPatients(
                    _buildPatientList(appointmentProvider.appointments),
                  );

                  if (patients.isEmpty) {
                    return ListView(
                      children: [
                        if (appointmentProvider.errorMessage != null)
                          Padding(
                            padding: EdgeInsets.all(20.w),
                            child: AppErrorBox(
                              message: appointmentProvider.errorMessage!,
                            ),
                          ),
                        SizedBox(height: 80.h),
                        Center(
                          child: Text(
                            'No patients found.',
                            style: AppTextStyles.bodySmall,
                          ),
                        ),
                      ],
                    );
                  }

                  return ListView.builder(
                    padding: EdgeInsets.fromLTRB(20.w, 0.h, 20.w, 120.h),
                    itemCount: patients.length,
                    itemBuilder: (context, index) {
                      final patient = patients[index];
                      return GestureDetector(
                        onTap: () {
                          AppRouter.goAppointment(
                            context,
                            patient.latestAppointment.id,
                          );
                        },
                        child: Container(
                          margin: EdgeInsets.only(bottom: 10.h),
                          padding: EdgeInsets.all(14.w),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              DoctorAvatar(
                                name: patient.fullName,
                                imageUrl: patient.avatarUrl,
                                size: 44.sp,
                                backgroundColor: AppColors.primary,
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      patient.fullName,
                                      style: AppTextStyles.label,
                                    ),
                                    if (patient.phone != null) ...[
                                      SizedBox(height: 4.h),
                                      Text(
                                        patient.phone!,
                                        style: AppTextStyles.bodySmall,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PatientEntry {
  const _PatientEntry({
    required this.patientId,
    required this.fullName,
    required this.phone,
    required this.latestAppointment,
    this.avatarUrl,
  });

  final String patientId;
  final String fullName;
  final String? phone;
  final String? avatarUrl;
  final AppointmentModel latestAppointment;
}

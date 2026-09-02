import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_fonts.dart';
import '../../design/app_text_styles.dart';
import '../../models/doctor_patient_list_item.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import '../patient/patient_formatters.dart';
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
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<DoctorPatientListItem> _filterPatients(List<DoctorPatientListItem> patients) {
    if (_searchQuery.isEmpty) {
      return patients;
    }

    final query = _searchQuery.toLowerCase();
    return patients.where((patient) {
      final nameMatch = patient.fullName.toLowerCase().contains(query);
      final phoneMatch = patient.phone?.toLowerCase().contains(query) ?? false;
      final idMatch = formatPatientDisplayId(patient.id).toLowerCase().contains(query);
      return nameMatch || phoneMatch || idMatch;
    }).toList();
  }

  String _subtitleFor(DoctorPatientListItem patient) {
    final parts = <String>[];
    if (patient.age != null) {
      parts.add('Age ${patient.age}');
    }
    if (patient.visitCount == 1) {
      parts.add('1 visit');
    } else {
      parts.add('${patient.visitCount} visits');
    }
    final latest = patient.latestAppointment;
    if (latest != null) {
      parts.add(formatShortVisitDate(latest.scheduledAt));
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return ColoredBox(
      color: AppColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: topInset),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 0.h),
            child: Text(
              'Patients',
              style: AppTextStyles.heading2.copyWith(
                color: AppColors.secondary,
                fontSize: 22.sp,
                fontWeight: AppFonts.light,
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 12.h),
            child: TextField(
              controller: _searchController,
              style: AppTextStyles.body,
              decoration: InputDecoration(
                hintText: 'Search by name, phone or ID',
                hintStyle: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppColors.textMuted,
                  size: 22.sp,
                ),
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16.w,
                  vertical: 14.h,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.trim();
                });
              },
            ),
          ),
          Expanded(
            child: Consumer<DoctorProvider>(
              builder: (context, doctorProvider, child) {
                if (doctorProvider.isLoadingPatients &&
                    doctorProvider.patients.isEmpty) {
                  return const AppLoadingSpinner(message: 'Loading patients...');
                }

                final patients = _filterPatients(doctorProvider.patients);

                return RefreshIndicator(
                  onRefresh: doctorProvider.loadPatients,
                  child: patients.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 120.h),
                          children: [
                            if (doctorProvider.patientsErrorMessage != null)
                              AppErrorBox(
                                message: doctorProvider.patientsErrorMessage!,
                              ),
                            SizedBox(height: 80.h),
                            Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.people_outline_rounded,
                                    size: 48.sp,
                                    color: AppColors.textMuted,
                                  ),
                                  SizedBox(height: 12.h),
                                  Text(
                                    _searchQuery.isEmpty
                                        ? 'No patients yet.'
                                        : 'No patients match your search.',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            20.w,
                            0,
                            20.w,
                            100 + bottomInset,
                          ),
                          itemCount: patients.length,
                          itemBuilder: (context, index) {
                            final patient = patients[index];
                            final appointmentId =
                                patient.latestAppointment?.id;

                            return Padding(
                              padding: EdgeInsets.only(bottom: 10.h),
                              child: Material(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16.r),
                                child: InkWell(
                                  onTap: appointmentId == null
                                      ? null
                                      : () {
                                          AppRouter.goAppointment(
                                            context,
                                            appointmentId,
                                          );
                                        },
                                  borderRadius: BorderRadius.circular(16.r),
                                  child: Container(
                                    padding: EdgeInsets.all(14.w),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16.r),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        DoctorAvatar(
                                          name: patient.fullName,
                                          seed: patient.id,
                                          imageUrl: patient.avatarUrl,
                                          size: 48.sp,
                                          backgroundColor: AppColors.primary,
                                        ),
                                        SizedBox(width: 14.w),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                patient.fullName,
                                                style: AppTextStyles.body
                                                    .copyWith(
                                                  color: AppColors.secondary,
                                                  fontSize: 15.sp,
                                                  fontWeight: AppFonts.light,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              SizedBox(height: 4.h),
                                              Text(
                                                _subtitleFor(patient),
                                                style: AppTextStyles.caption
                                                    .copyWith(
                                                  color: AppColors.textMuted,
                                                  fontSize: 12.sp,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              if (patient.phone != null) ...[
                                                SizedBox(height: 2.h),
                                                Text(
                                                  patient.phone!,
                                                  style: AppTextStyles.caption
                                                      .copyWith(
                                                    color: AppColors.textMuted,
                                                    fontSize: 11.sp,
                                                  ),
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
                                ),
                              ),
                            );
                          },
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

String formatShortVisitDate(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final visitDay = DateTime(date.year, date.month, date.day);
  final diff = today.difference(visitDay).inDays;

  if (diff == 0) {
    return 'Last visit today';
  }
  if (diff == 1) {
    return 'Last visit yesterday';
  }
  if (diff < 7) {
    return 'Last visit $diff days ago';
  }

  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return 'Last visit ${months[date.month - 1]} ${date.day}';
}

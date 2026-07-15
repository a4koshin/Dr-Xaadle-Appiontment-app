import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/availability_model.dart';
import '../../models/enums/day_of_week.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import 'doctor_formatters.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ScheduleManagerScreen extends StatefulWidget {
  const ScheduleManagerScreen({super.key});

  @override
  State<ScheduleManagerScreen> createState() => _ScheduleManagerScreenState();
}

class _DaySchedule {
  _DaySchedule({required this.day});

  final DayOfWeek day;
  bool isActive = false;
  TimeOfDay startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay endTime = const TimeOfDay(hour: 17, minute: 0);
  int slotMinutes = 30;
}

class _ScheduleManagerScreenState extends State<ScheduleManagerScreen> {
  final List<_DaySchedule> _days = [];
  int _defaultSlotMinutes = 30;

  @override
  void initState() {
    super.initState();
    for (final day in allDaysOfWeek()) {
      _days.add(_DaySchedule(day: day));
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSchedule();
    });
  }

  void _applyAvailability(List<AvailabilityModel> availability) {
    for (final daySchedule in _days) {
      daySchedule.isActive = false;
    }

    for (final slot in availability) {
      for (final daySchedule in _days) {
        if (daySchedule.day == slot.dayOfWeek) {
          daySchedule.isActive = slot.isActive;
          daySchedule.startTime = parseTimeString(slot.startTime);
          daySchedule.endTime = parseTimeString(slot.endTime);
          daySchedule.slotMinutes = slot.slotMinutes;
          _defaultSlotMinutes = slot.slotMinutes;
        }
      }
    }

    setState(() {});
  }

  Future<void> _loadSchedule() async {
    final doctorProvider = context.read<DoctorProvider>();
    await doctorProvider.loadProfile();

    final profile = doctorProvider.doctorUser?.doctorProfile;
    if (profile != null) {
      _applyAvailability(profile.availability);
    }
  }

  Future<void> _pickTime(_DaySchedule daySchedule, bool isStart) async {
    final initial = isStart ? daySchedule.startTime : daySchedule.endTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );

    if (picked == null) {
      return;
    }

    setState(() {
      if (isStart) {
        daySchedule.startTime = picked;
      } else {
        daySchedule.endTime = picked;
      }
    });
  }

  Future<void> _saveSchedule() async {
    final slots = <Map<String, dynamic>>[];

    for (final daySchedule in _days) {
      if (!daySchedule.isActive) {
        continue;
      }

      slots.add({
        'dayOfWeek': daySchedule.day.value,
        'startTime': formatTimeOfDay(daySchedule.startTime),
        'endTime': formatTimeOfDay(daySchedule.endTime),
        'slotMinutes': daySchedule.slotMinutes,
        'isActive': true,
      });
    }

    final success = await context.read<DoctorProvider>().updateAvailability(
          slots,
        );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Schedule saved.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Schedule manager'),
      ),
      body: Consumer<DoctorProvider>(
        builder: (context, doctorProvider, child) {
          if (doctorProvider.isLoading && doctorProvider.doctorUser == null) {
            return const AppLoadingSpinner(message: 'Loading schedule...');
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.all(20.w),
                  children: [
                    if (doctorProvider.errorMessage != null)
                      Padding(
                        padding: EdgeInsets.only(bottom: 16.h),
                        child: AppErrorBox(
                          message: doctorProvider.errorMessage!,
                        ),
                      ),
                    Text(
                      'Set your available days and hours',
                      style: AppTextStyles.bodySmall,
                    ),
                    SizedBox(height: 16.h),
                    ..._days.map((daySchedule) {
                      return Container(
                        margin: EdgeInsets.only(bottom: 12.h),
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    dayOfWeekLabel(daySchedule.day),
                                    style: AppTextStyles.label,
                                  ),
                                ),
                                Switch(
                                  value: daySchedule.isActive,
                                  onChanged: (value) {
                                    setState(() {
                                      daySchedule.isActive = value;
                                      if (daySchedule.slotMinutes == 0) {
                                        daySchedule.slotMinutes =
                                            _defaultSlotMinutes;
                                      }
                                    });
                                  },
                                ),
                              ],
                            ),
                            if (daySchedule.isActive) ...[
                              SizedBox(height: 10.h),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () {
                                        _pickTime(daySchedule, true);
                                      },
                                      child: Text(
                                        'Start ${formatTimeOfDay(daySchedule.startTime)}',
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () {
                                        _pickTime(daySchedule, false);
                                      },
                                      child: Text(
                                        'End ${formatTimeOfDay(daySchedule.endTime)}',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 10.h),
                              Row(
                                children: [
                                  Text(
                                    'Slot length (min)',
                                    style: AppTextStyles.bodySmall,
                                  ),
                                  SizedBox(width: 12.w),
                                  DropdownButton<int>(
                                    value: daySchedule.slotMinutes,
                                    items: const [15, 20, 30, 45, 60]
                                        .map(
                                          (minutes) => DropdownMenuItem(
                                            value: minutes,
                                            child: Text('$minutes'),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (value) {
                                      if (value == null) return;
                                      setState(() {
                                        daySchedule.slotMinutes = value;
                                        _defaultSlotMinutes = value;
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.all(20.w),
                child: AppButton(
                  label: 'Save schedule',
                  isLoading: doctorProvider.isLoading,
                  onPressed:
                      doctorProvider.isLoading ? null : _saveSchedule,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_fonts.dart';
import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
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
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.background,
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
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 24.h),
                  children: [
                    if (doctorProvider.errorMessage != null)
                      Padding(
                        padding: EdgeInsets.only(bottom: 16.h),
                        child: AppErrorBox(
                          message: doctorProvider.errorMessage!,
                        ),
                      ),
                    Text(
                      'Turn on a day, then set start, end, and slot length.',
                      style: AppTextStyles.bodySmall,
                    ),
                    Padding(
                      padding: EdgeInsets.only(top: 24.h, bottom: 4.h),
                      child: Text(
                        'WEEKLY HOURS',
                        style: AppTextStyles.overline.copyWith(
                          color: AppColors.textMuted,
                          fontWeight: AppFonts.light,
                        ),
                      ),
                    ),
                    for (var i = 0; i < _days.length; i++) ...[
                      _DayScheduleRow(
                        schedule: _days[i],
                        onActiveChanged: (value) {
                          setState(() {
                            _days[i].isActive = value;
                            if (_days[i].slotMinutes == 0) {
                              _days[i].slotMinutes = _defaultSlotMinutes;
                            }
                          });
                        },
                        onPickStart: () => _pickTime(_days[i], true),
                        onPickEnd: () => _pickTime(_days[i], false),
                        onSlotChanged: (value) {
                          setState(() {
                            _days[i].slotMinutes = value;
                            _defaultSlotMinutes = value;
                          });
                        },
                      ),
                      if (i != _days.length - 1)
                        Divider(height: 1.h, color: AppColors.border),
                    ],
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    20.w,
                    12.h,
                    20.w,
                    12.h + bottomInset,
                  ),
                  child: AppButton(
                    label: 'Save schedule',
                    isLoading: doctorProvider.isLoading,
                    onPressed:
                        doctorProvider.isLoading ? null : _saveSchedule,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DayScheduleRow extends StatelessWidget {
  const _DayScheduleRow({
    required this.schedule,
    required this.onActiveChanged,
    required this.onPickStart,
    required this.onPickEnd,
    required this.onSlotChanged,
  });

  final _DaySchedule schedule;
  final ValueChanged<bool> onActiveChanged;
  final VoidCallback onPickStart;
  final VoidCallback onPickEnd;
  final ValueChanged<int> onSlotChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dayOfWeekLabel(schedule.day),
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.secondary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      schedule.isActive
                          ? '${formatTimeOfDay(schedule.startTime)} – ${formatTimeOfDay(schedule.endTime)} · ${schedule.slotMinutes} min'
                          : 'Unavailable',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              Switch(
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                value: schedule.isActive,
                onChanged: onActiveChanged,
              ),
            ],
          ),
          if (schedule.isActive) ...[
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  child: _TimeField(
                    label: 'Start',
                    value: formatTimeOfDay(schedule.startTime),
                    onTap: onPickStart,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  child: Text(
                    '–',
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                Expanded(
                  child: _TimeField(
                    label: 'End',
                    value: formatTimeOfDay(schedule.endTime),
                    onTap: onPickEnd,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            _SlotField(
              value: schedule.slotMinutes,
              onChanged: onSlotChanged,
            ),
          ],
        ],
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(AppIconly.time, size: 18.sp),
        ),
        child: Text(
          value,
          style: AppTextStyles.body.copyWith(color: AppColors.secondary),
        ),
      ),
    );
  }
}

class _SlotField extends StatelessWidget {
  const _SlotField({
    required this.value,
    required this.onChanged,
  });

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Slot length',
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          isExpanded: true,
          isDense: true,
          value: value,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.textMuted,
            size: 20.sp,
          ),
          style: AppTextStyles.body.copyWith(color: AppColors.secondary),
          items: const [15, 20, 30, 45, 60]
              .map(
                (minutes) => DropdownMenuItem(
                  value: minutes,
                  child: Text('$minutes min'),
                ),
              )
              .toList(),
          onChanged: (next) {
            if (next == null) return;
            onChanged(next);
          },
        ),
      ),
    );
  }
}

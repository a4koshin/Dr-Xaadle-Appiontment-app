import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_responsive.dart';
import '../../design/app_text_styles.dart';
import '../../state/appointment_provider.dart';
import '../../state/doctor_provider.dart';
import '../../state/waitlist_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import 'patient_formatters.dart';
import 'widgets/booking_flow_header.dart';
import '../../../router/app_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

enum _DayPeriod { morning, afternoon, evening }

class _SlotItem {
  const _SlotItem({
    required this.time,
    required this.available,
    required this.period,
  });

  final String time;
  final bool available;
  final _DayPeriod period;
}

class AvailabilityPickerScreen extends StatefulWidget {
  const AvailabilityPickerScreen({super.key});

  @override
  State<AvailabilityPickerScreen> createState() =>
      _AvailabilityPickerScreenState();
}

class _AvailabilityPickerScreenState extends State<AvailabilityPickerScreen> {
  DateTime? _selectedDate;
  String? _selectedSlot;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DoctorProvider>().loadProfile();
    });
  }

  List<DateTime> get _carouselDates {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    return List.generate(14, (index) => start.add(Duration(days: index)));
  }

  Future<void> _selectDate(DateTime date) async {
    setState(() {
      _selectedDate = date;
      _selectedSlot = null;
    });
    final doctorProvider = context.read<DoctorProvider>();
    await doctorProvider.loadSlots(toApiDate(date));
    if (!mounted) {
      return;
    }

    final hasAvailable = _readSlots(doctorProvider).any((s) => s.available);
    if (!hasAvailable) {
      await context.read<WaitlistProvider>().checkStatus(toApiDate(date));
    }
  }

  List<_SlotItem> _readSlots(DoctorProvider provider) {
    final slotsData = provider.availableSlots;
    if (slotsData == null) {
      return [];
    }

    final slots = slotsData['slots'];
    if (slots is! List) {
      return [];
    }

    final result = <_SlotItem>[];
    for (final slot in slots) {
      if (slot is! Map<String, dynamic>) {
        continue;
      }

      final time = slot['time'];
      if (time is! String) {
        continue;
      }

      final dateTime = DateTime.parse(time).toLocal();
      final hour = dateTime.hour;

      _DayPeriod period;
      if (hour < 12) {
        period = _DayPeriod.morning;
      } else if (hour < 18) {
        period = _DayPeriod.afternoon;
      } else {
        period = _DayPeriod.evening;
      }

      result.add(
        _SlotItem(
          time: time,
          available: slot['available'] == true,
          period: period,
        ),
      );
    }

    return result;
  }

  void _continueToTriage() {
    if (_selectedSlot == null) {
      return;
    }

    context.read<AppointmentProvider>().setBookingDraft(
          scheduledAt: _selectedSlot,
        );

    AppRouter.goAppointmentBook(context);
  }

  String _doctorName(DoctorProvider doctorProvider) {
    final name = doctorProvider.doctorUser?.fullName.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
    return 'Dr. Xaadle';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Consumer2<DoctorProvider, WaitlistProvider>(
          builder: (context, doctorProvider, waitlistProvider, child) {
            final doctorName = _doctorName(doctorProvider);
            final slots = _readSlots(doctorProvider);
            final hasAvailable = slots.any((slot) => slot.available);
            final monthLabel = formatMonthYearLabel(
              _selectedDate ?? DateTime.now(),
            );

            return AppResponsive.constrainContent(
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 20.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BookingFlowHeader(
                          doctorName: doctorName,
                          subtitle: 'Pick a time',
                          activeStep: 2,
                        ),
                        SizedBox(height: 24.h),
                        if (doctorProvider.errorMessage != null)
                          Padding(
                            padding: EdgeInsets.only(bottom: 16.h),
                            child: AppErrorBox(
                              message: doctorProvider.errorMessage!,
                            ),
                          ),
                        Text(
                          monthLabel,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textMuted,
                            letterSpacing: 0.6,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        SizedBox(
                          height: 88.h,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _carouselDates.length,
                            separatorBuilder: (context, index) =>
                                SizedBox(width: 10.w),
                            itemBuilder: (context, index) {
                              final date = _carouselDates[index];
                              final isSelected = _selectedDate != null &&
                                  _isSameDay(date, _selectedDate!);

                              return _DateCarouselCard(
                                date: date,
                                isSelected: isSelected,
                                onTap: () => _selectDate(date),
                              );
                            },
                          ),
                        ),
                        SizedBox(height: 28.h),
                        if (_selectedDate == null)
                          const _SelectDayEmptyState()
                        else if (doctorProvider.isLoading)
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 48.h),
                            child: AppLoadingSpinner(
                              message: 'Loading slots...',
                            ),
                          )
                        else if (!hasAvailable)
                          _FullyBookedWaitlistCard(
                            date: _selectedDate!,
                            isOnWaitlist:
                                waitlistProvider.isOnWaitlistForSelectedDate,
                            isSubmitting: waitlistProvider.isSubmitting,
                            onJoinWaitlist: () {
                              AppRouter.goJoinWaitlist(
                                context,
                                toApiDate(_selectedDate!),
                              );
                            },
                            onLeaveWaitlist: () {
                              context.read<WaitlistProvider>().leave(
                                    toApiDate(_selectedDate!),
                                  );
                            },
                          )
                        else
                          _TimeSlotSections(
                            slots: slots,
                            selectedSlot: _selectedSlot,
                            onSlotSelected: (time) {
                              setState(() {
                                _selectedSlot = time;
                              });
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 0.h, 20.w, 16.h),
                  child: AppButton(
                    label: 'Continue →',
                    onPressed: _selectedSlot == null ? null : _continueToTriage,
                  ),
                ),
              ],
            ),
            );
          },
        ),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _DateCarouselCard extends StatelessWidget {
  const _DateCarouselCard({
    required this.date,
    required this.isSelected,
    required this.onTap,
  });

  final DateTime date;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dayTextColor =
        isSelected ? AppColors.textOnPrimary : AppColors.textMuted;
    final dateTextColor =
        isSelected ? AppColors.textOnPrimary : AppColors.secondary;
    final subTextColor = isSelected
        ? AppColors.textOnPrimary.withValues(alpha: 0.85)
        : AppColors.textMuted;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64.w,
        padding: EdgeInsets.symmetric(vertical: 10.h),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              formatDateCarouselDay(date),
              style: AppTextStyles.caption.copyWith(
                color: dayTextColor,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              '${date.day}',
              style: AppTextStyles.heading4.copyWith(
                color: dateTextColor,
                fontSize: 18.sp,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              formatDateCarouselSubLabel(date),
              style: AppTextStyles.caption.copyWith(
                color: subTextColor,
                fontSize: 11.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectDayEmptyState extends StatelessWidget {
  const _SelectDayEmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 48.h),
      child: Column(
        children: [
          Container(
            width: 64.w,
            height: 64.h,
            decoration: const BoxDecoration(
              color: AppColors.fieldFill,
              shape: BoxShape.circle,
            ),
            child: Icon(
              AppIconly.emptyCalendar,
              color: AppColors.textMuted,
              size: 28.sp,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'Select a day to see available times',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _FullyBookedWaitlistCard extends StatelessWidget {
  const _FullyBookedWaitlistCard({
    required this.date,
    required this.isOnWaitlist,
    required this.isSubmitting,
    required this.onJoinWaitlist,
    required this.onLeaveWaitlist,
  });

  final DateTime date;
  final bool isOnWaitlist;
  final bool isSubmitting;
  final VoidCallback onJoinWaitlist;
  final VoidCallback onLeaveWaitlist;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 32.h),
      child: Column(
        children: [
          Container(
            width: 64.w,
            height: 64.h,
            decoration: const BoxDecoration(
              color: AppColors.fieldFill,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isOnWaitlist
                  ? Icons.check_circle_rounded
                  : AppIconly.emptyCalendar,
              color: isOnWaitlist ? AppColors.primary : AppColors.textMuted,
              size: 28.sp,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'This day is fully booked',
            style: AppTextStyles.label.copyWith(color: AppColors.secondary),
          ),
          SizedBox(height: 6.h),
          Text(
            isOnWaitlist
                ? 'You\'re on the waitlist. We\'ll notify you if a slot opens.'
                : 'Join the waitlist and we\'ll notify you the moment a slot opens.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          SizedBox(height: 20.h),
          if (isOnWaitlist)
            AppButton(
              label: 'Leave waitlist',
              variant: AppButtonVariant.outline,
              isExpanded: false,
              isLoading: isSubmitting,
              onPressed: isSubmitting ? null : onLeaveWaitlist,
            )
          else
            AppButton(
              label: 'Join waitlist',
              isExpanded: false,
              onPressed: onJoinWaitlist,
            ),
        ],
      ),
    );
  }
}

class _TimeSlotSections extends StatelessWidget {
  const _TimeSlotSections({
    required this.slots,
    required this.selectedSlot,
    required this.onSlotSelected,
  });

  final List<_SlotItem> slots;
  final String? selectedSlot;
  final ValueChanged<String> onSlotSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_hasPeriod(_DayPeriod.morning)) ...[
          _PeriodSection(
            title: 'Morning',
            slots: _forPeriod(_DayPeriod.morning),
            selectedSlot: selectedSlot,
            onSlotSelected: onSlotSelected,
          ),
          SizedBox(height: 20.h),
        ],
        if (_hasPeriod(_DayPeriod.afternoon)) ...[
          _PeriodSection(
            title: 'Afternoon',
            slots: _forPeriod(_DayPeriod.afternoon),
            selectedSlot: selectedSlot,
            onSlotSelected: onSlotSelected,
          ),
          SizedBox(height: 20.h),
        ],
        if (_hasPeriod(_DayPeriod.evening))
          _PeriodSection(
            title: 'Evening',
            slots: _forPeriod(_DayPeriod.evening),
            selectedSlot: selectedSlot,
            onSlotSelected: onSlotSelected,
          ),
      ],
    );
  }

  bool _hasPeriod(_DayPeriod period) {
    return slots.any((slot) => slot.period == period);
  }

  List<_SlotItem> _forPeriod(_DayPeriod period) {
    return slots.where((slot) => slot.period == period).toList();
  }
}

class _PeriodSection extends StatelessWidget {
  const _PeriodSection({
    required this.title,
    required this.slots,
    required this.selectedSlot,
    required this.onSlotSelected,
  });

  final String title;
  final List<_SlotItem> slots;
  final String? selectedSlot;
  final ValueChanged<String> onSlotSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              AppIconly.time,
              size: 16.sp,
              color: AppColors.textMuted,
            ),
            SizedBox(width: 6.w),
            Text(
              title,
              style: AppTextStyles.label.copyWith(
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: slots.map((slot) {
            return _TimeSlotChip(
              label: formatSlotTimeAmPm(slot.time),
              isSelected: slot.time == selectedSlot,
              isAvailable: slot.available,
              onTap: slot.available
                  ? () => onSlotSelected(slot.time)
                  : null,
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _TimeSlotChip extends StatelessWidget {
  const _TimeSlotChip({
    required this.label,
    required this.isSelected,
    required this.isAvailable,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final bool isAvailable;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: AppResponsive.slotChipWidth(context),
        padding: EdgeInsets.symmetric(vertical: 12.h),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: !isAvailable
              ? AppColors.fieldFill
              : isSelected
                  ? AppColors.primary
                  : AppColors.surface,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.label.copyWith(
            fontSize: 13.sp,
            color: !isAvailable
                ? AppColors.textMuted
                : isSelected
                    ? AppColors.textOnPrimary
                    : AppColors.secondary,
            decoration: !isAvailable ? TextDecoration.lineThrough : null,
            decorationColor: AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

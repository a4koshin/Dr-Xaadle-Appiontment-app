import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/appointment_provider.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import 'patient_formatters.dart';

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

class RescheduleAppointmentScreen extends StatefulWidget {
  const RescheduleAppointmentScreen({super.key, required this.appointmentId});

  final String appointmentId;

  @override
  State<RescheduleAppointmentScreen> createState() =>
      _RescheduleAppointmentScreenState();
}

class _RescheduleAppointmentScreenState
    extends State<RescheduleAppointmentScreen> {
  DateTime? _selectedDate;
  String? _selectedSlot;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppointmentProvider>().loadAppointmentById(
            widget.appointmentId,
          );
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
    await context.read<DoctorProvider>().loadSlots(toApiDate(date));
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

  Future<void> _confirmReschedule() async {
    if (_selectedSlot == null) {
      return;
    }

    final provider = context.read<AppointmentProvider>();
    final success = await provider.rescheduleAppointment(
      appointmentId: widget.appointmentId,
      scheduledAt: _selectedSlot!,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Appointment rescheduled. Awaiting doctor confirmation.',
          ),
        ),
      );
    }
  }

  String _doctorName(DoctorProvider doctorProvider) {
    final name = doctorProvider.doctorUser?.fullName.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
    return 'Dr. Xaadle';
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Consumer2<AppointmentProvider, DoctorProvider>(
          builder: (context, appointmentProvider, doctorProvider, child) {
            final appointment = appointmentProvider.currentAppointment;
            final doctorName = _doctorName(doctorProvider);
            final slots = _readSlots(doctorProvider);
            final monthLabel = formatMonthYearLabel(
              _selectedDate ?? DateTime.now(),
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _RescheduleHeader(doctorName: doctorName),
                        if (appointment != null) ...[
                          const SizedBox(height: 16),
                          _CurrentSlotCard(
                            label: formatReviewDate(appointment.scheduledAt),
                            time: formatHeroTime(appointment.scheduledAt),
                          ),
                        ],
                        const SizedBox(height: 20),
                        if (appointmentProvider.errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: AppErrorBox(
                              message: appointmentProvider.errorMessage!,
                            ),
                          ),
                        if (doctorProvider.errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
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
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 88,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _carouselDates.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: 10),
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
                        const SizedBox(height: 28),
                        if (_selectedDate == null)
                          const _SelectDayEmptyState()
                        else if (doctorProvider.isLoading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: AppLoadingSpinner(
                              message: 'Loading slots...',
                            ),
                          )
                        else if (slots.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 48),
                            child: Center(
                              child: Text(
                                'No slots available for this day.',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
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
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: AppButton(
                    label: 'Confirm reschedule →',
                    isLoading: appointmentProvider.isLoading,
                    onPressed: _selectedSlot == null
                        ? null
                        : _confirmReschedule,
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

class _RescheduleHeader extends StatelessWidget {
  const _RescheduleHeader({required this.doctorName});

  final String doctorName;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
          color: AppColors.fieldFill,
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
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reschedule with $doctorName',
                style: AppTextStyles.heading4.copyWith(
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Pick a new time',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CurrentSlotCard extends StatelessWidget {
  const _CurrentSlotCard({required this.label, required this.time});

  final String label;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(AppIconly.calendar, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Currently $label at $time',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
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
        width: 64,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              formatDateCarouselDay(date),
              style: AppTextStyles.caption.copyWith(color: dayTextColor),
            ),
            const SizedBox(height: 4),
            Text(
              '${date.day}',
              style: AppTextStyles.heading4.copyWith(
                color: dateTextColor,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              formatDateCarouselSubLabel(date),
              style: AppTextStyles.caption.copyWith(
                color: subTextColor,
                fontSize: 11,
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
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.fieldFill,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              AppIconly.emptyCalendar,
              color: AppColors.textMuted,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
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
          const SizedBox(height: 20),
        ],
        if (_hasPeriod(_DayPeriod.afternoon)) ...[
          _PeriodSection(
            title: 'Afternoon',
            slots: _forPeriod(_DayPeriod.afternoon),
            selectedSlot: selectedSlot,
            onSlotSelected: onSlotSelected,
          ),
          const SizedBox(height: 20),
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
            const Icon(AppIconly.time, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 6),
            Text(title, style: AppTextStyles.label),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: slots.map((slot) {
            return _TimeSlotChip(
              label: formatSlotTimeAmPm(slot.time),
              isSelected: slot.time == selectedSlot,
              isAvailable: slot.available,
              onTap: slot.available ? () => onSlotSelected(slot.time) : null,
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
        width: (MediaQuery.sizeOf(context).width - 60) / 3,
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: !isAvailable
              ? AppColors.fieldFill
              : isSelected
                  ? AppColors.primary
                  : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.label.copyWith(
            fontSize: 13,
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

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../state/appointment_provider.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import 'patient_formatters.dart';
import '../../../router/app_router.dart';

class AvailabilityPickerScreen extends StatefulWidget {
  const AvailabilityPickerScreen({super.key});

  @override
  State<AvailabilityPickerScreen> createState() =>
      _AvailabilityPickerScreenState();
}

class _AvailabilityPickerScreenState extends State<AvailabilityPickerScreen> {
  late DateTime _selectedDate;
  String? _selectedSlot;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSlots();
    });
  }

  Future<void> _loadSlots() async {
    final doctorProvider = context.read<DoctorProvider>();
    await doctorProvider.loadSlots(toApiDate(_selectedDate));
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );

    if (picked == null) {
      return;
    }

    setState(() {
      _selectedDate = picked;
      _selectedSlot = null;
    });
    await _loadSlots();
  }

  List<Map<String, dynamic>> _readSlots(DoctorProvider provider) {
    final slotsData = provider.availableSlots;
    if (slotsData == null) {
      return [];
    }

    final slots = slotsData['slots'];
    if (slots is! List) {
      return [];
    }

    final result = <Map<String, dynamic>>[];
    for (final slot in slots) {
      if (slot is Map<String, dynamic>) {
        result.add(slot);
      }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Choose a time'),
      ),
      body: Consumer<DoctorProvider>(
        builder: (context, doctorProvider, child) {
          final slots = _readSlots(doctorProvider);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Select date', style: AppTextStyles.heading4),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today_rounded),
                      label: Text(formatShortDate(_selectedDate)),
                    ),
                    const SizedBox(height: 20),
                    Text('Available slots', style: AppTextStyles.heading4),
                    if (doctorProvider.errorMessage != null) ...[
                      const SizedBox(height: 12),
                      AppErrorBox(message: doctorProvider.errorMessage!),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: doctorProvider.isLoading
                    ? const AppLoadingSpinner(message: 'Loading slots...')
                    : slots.isEmpty
                        ? Center(
                            child: Text(
                              'No slots available for this day.',
                              style: AppTextStyles.bodySmall,
                            ),
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: 2.2,
                            ),
                            itemCount: slots.length,
                            itemBuilder: (context, index) {
                              final slot = slots[index];
                              final time = slot['time'];
                              final available = slot['available'] == true;
                              final timeText = time is String
                                  ? formatSlotTime(time)
                                  : '--:--';
                              final isSelected = time == _selectedSlot;

                              return GestureDetector(
                                onTap: available && time is String
                                    ? () {
                                        setState(() {
                                          _selectedSlot = time;
                                        });
                                      }
                                    : null,
                                child: Container(
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: !available
                                        ? AppColors.surfaceVariant
                                        : isSelected
                                            ? AppColors.primary
                                            : AppColors.surface,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.primary
                                          : AppColors.border,
                                    ),
                                  ),
                                  child: Text(
                                    timeText,
                                    style: AppTextStyles.label.copyWith(
                                      color: !available
                                          ? AppColors.textMuted
                                          : isSelected
                                              ? AppColors.textOnPrimary
                                              : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: AppButton(
                  label: 'Continue',
                  onPressed: _selectedSlot == null ? null : _continueToTriage,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

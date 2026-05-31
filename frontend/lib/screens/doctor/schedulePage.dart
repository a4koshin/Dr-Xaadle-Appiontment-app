import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/doctorController.dart';
import '../../app/theme/appColors.dart';
import '../../app/routes/appRoutes.dart';
import '../../widgets/doctorBottomNav.dart';
import '../../controllers/navigationController.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  final DoctorController _doctorController = Get.find<DoctorController>();

  final List<String> _days = [
    'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY',
    'FRIDAY', 'SATURDAY', 'SUNDAY',
  ];

  final List<String> _dayLabels = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday',
    'Friday', 'Saturday', 'Sunday',
  ];

  final Map<String, bool> _activeDays = {
    'MONDAY': false, 'TUESDAY': false, 'WEDNESDAY': false,
    'THURSDAY': false, 'FRIDAY': false, 'SATURDAY': false, 'SUNDAY': false,
  };

  final Map<String, TimeOfDay> _startTimes = {};
  final Map<String, TimeOfDay> _endTimes = {};
  final Map<String, int> _slotMinutes = {};

  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _initDefaults();
    if (_doctorController.doctorProfile.value != null) {
      _loadExistingAvailability();
    } else {
      _doctorController.fetchDoctorProfile().then((_) {
        if (mounted) setState(() => _loadExistingAvailability());
      });
    }
  }

  void _initDefaults() {
    for (final day in _days) {
      _startTimes[day] = const TimeOfDay(hour: 9, minute: 0);
      _endTimes[day] = const TimeOfDay(hour: 17, minute: 0);
      _slotMinutes[day] = 30;
    }
  }

  void _loadExistingAvailability() {
    final profile = _doctorController.doctorProfile.value;
    if (profile?.doctorProfile == null) return;

    for (final avail in profile!.doctorProfile!.availability) {
      final day = avail.dayOfWeek;
      _activeDays[day] = avail.isActive;

      final startParts = avail.startTime.split(':');
      final endParts = avail.endTime.split(':');

      _startTimes[day] = TimeOfDay(
        hour: int.parse(startParts[0]),
        minute: int.parse(startParts[1]),
      );
      _endTimes[day] = TimeOfDay(
        hour: int.parse(endParts[0]),
        minute: int.parse(endParts[1]),
      );
      _slotMinutes[day] = avail.slotMinutes;
    }

    setState(() {});
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _formatTimeDisplay(TimeOfDay time) {
    final hour = time.hour == 0
        ? 12
        : time.hour > 12
            ? time.hour - 12
            : time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour < 12 ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  Future<void> _pickTime(String day, bool isStart) async {
    final initial = isStart ? _startTimes[day]! : _endTimes[day]!;
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.primary),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTimes[day] = picked;
        } else {
          _endTimes[day] = picked;
        }
      });
    }
  }

  Future<void> _saveAvailability() async {
    setState(() => _isSaving = true);

    final slots = <Map<String, dynamic>>[];
    for (final day in _days) {
      if (_activeDays[day] == true) {
        slots.add({
          'dayOfWeek': day,
          'startTime': _formatTime(_startTimes[day]!),
          'endTime': _formatTime(_endTimes[day]!),
          'slotMinutes': _slotMinutes[day],
          'isActive': true,
        });
      }
    }

    final success = await _doctorController.updateAvailability(slots);
    if (mounted) {
      setState(() {
        _isSaving = false;
        if (success) _isEditing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: GestureDetector(
          onTap: () {
            if (_isEditing) {
              setState(() => _isEditing = false);
            } else if (Navigator.of(context).canPop()) {
              Get.back();
            } else {
              Get.find<NavigationController>().doctorTabIndex.value = 0;
            }
          },
          child: const Icon(
            Icons.arrow_back_ios_rounded,
            color: AppColors.dark,
            size: 20,
          ),
        ),
        title: Text(
          'My Schedule',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: _isEditing ? _buildEditMode() : _buildViewMode(),
      ),
      bottomNavigationBar: const DoctorBottomNav(currentIndex: 3),
    );
  }

  // ── View mode ──────────────────────────────────────────────
  Widget _buildViewMode() {
    final activeDays = _days.where((d) => _activeDays[d] == true).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row with Edit button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Weekly Schedule',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
            GestureDetector(
              onTap: () => setState(() => _isEditing = true),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.edit_rounded,
                        size: 14, color: AppColors.primary),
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

        if (activeDays.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 40, color: AppColors.textHint),
                const SizedBox(height: 12),
                Text(
                  'No schedule set yet.',
                  style: GoogleFonts.inter(
                      fontSize: 14, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => setState(() => _isEditing = true),
                  child: Text(
                    'Tap Edit to set your availability',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: List.generate(_days.length, (i) {
                final day = _days[i];
                final label = _dayLabels[i];
                final isActive = _activeDays[day] == true;
                final isLast = i == _days.length - 1;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 90,
                            child: Text(
                              label,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isActive
                                    ? AppColors.dark
                                    : AppColors.textHint,
                              ),
                            ),
                          ),
                          if (isActive) ...[
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${_formatTimeDisplay(_startTimes[day]!)} – ${_formatTimeDisplay(_endTimes[day]!)}',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.primary.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${_slotMinutes[day]}m',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ] else ...[
                            const SizedBox(width: 14),
                            Text(
                              'Closed',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppColors.textHint,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (!isLast)
                      const Divider(
                          color: AppColors.border, height: 1,
                          indent: 16, endIndent: 16),
                  ],
                );
              }),
            ),
          ),

        const SizedBox(height: 32),
      ],
    );
  }

  // ── Edit mode ──────────────────────────────────────────────
  Widget _buildEditMode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with Cancel
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Edit Schedule',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
            GestureDetector(
              onTap: () {
                _loadExistingAvailability();
                setState(() => _isEditing = false);
              },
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

        const SizedBox(height: 6),

        // Info banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.07),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline_rounded,
                  color: AppColors.primary, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Toggle days on/off and set your working hours.',
                  style: GoogleFonts.inter(
                      fontSize: 12, color: AppColors.primary, height: 1.4),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Days list
        ...List.generate(_days.length, (index) {
          final day = _days[index];
          final label = _dayLabels[index];
          final isActive = _activeDays[day] ?? false;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isActive
                    ? AppColors.primary.withOpacity(0.3)
                    : AppColors.border,
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color:
                            isActive ? AppColors.dark : AppColors.textHint,
                      ),
                    ),
                    Switch(
                      value: isActive,
                      onChanged: (v) =>
                          setState(() => _activeDays[day] = v),
                      activeThumbColor: AppColors.primary,
                      activeTrackColor: AppColors.primary.withOpacity(0.3),
                    ),
                  ],
                ),

                if (isActive) ...[
                  const Divider(color: AppColors.border, height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTimePicker(
                          label: 'Start',
                          time: _startTimes[day]!,
                          onTap: () => _pickTime(day, true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTimePicker(
                          label: 'End',
                          time: _endTimes[day]!,
                          onTap: () => _pickTime(day, false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Slot Duration',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Row(
                        children: [15, 30, 45, 60]
                            .map((min) => GestureDetector(
                                  onTap: () => setState(
                                      () => _slotMinutes[day] = min),
                                  child: Container(
                                    margin: const EdgeInsets.only(left: 6),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: _slotMinutes[day] == min
                                          ? AppColors.primary
                                          : AppColors.background,
                                      borderRadius:
                                          BorderRadius.circular(8),
                                      border: Border.all(
                                        color: _slotMinutes[day] == min
                                            ? AppColors.primary
                                            : AppColors.border,
                                      ),
                                    ),
                                    child: Text(
                                      '${min}m',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: _slotMinutes[day] == min
                                            ? AppColors.white
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        }),

        const SizedBox(height: 8),

        // Save button
        ElevatedButton(
          onPressed: _isSaving ? null : _saveAvailability,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.white,
            minimumSize: const Size(double.infinity, 54),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
            disabledBackgroundColor: AppColors.primary.withOpacity(0.5),
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.white),
                  ),
                )
              : Text(
                  'Save Schedule',
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
        ),

        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildTimePicker({
    required String label,
    required TimeOfDay time,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.access_time_rounded,
                size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: GoogleFonts.inter(
                        fontSize: 10, color: AppColors.textHint)),
                Text(
                  time.format(context),
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.dark),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

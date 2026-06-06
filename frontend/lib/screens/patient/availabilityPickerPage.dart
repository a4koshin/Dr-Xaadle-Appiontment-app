import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../controllers/doctorController.dart';
import '../../data/repositories/waitlistRepository.dart';
import '../../app/theme/appColors.dart';
import '../../app/routes/appRoutes.dart';
import '../../app/theme/appIcons.dart';

class AvailabilityPickerPage extends StatefulWidget {
  const AvailabilityPickerPage({super.key});

  @override
  State<AvailabilityPickerPage> createState() => _AvailabilityPickerPageState();
}

class _AvailabilityPickerPageState extends State<AvailabilityPickerPage> {
  final DoctorController _doctorController = Get.find<DoctorController>();
  final WaitlistRepository _waitlistRepository = WaitlistRepository();

  DateTime _selectedDate = DateTime.now();
  final DateTime _firstDay = DateTime.now();
  final DateTime _lastDay = DateTime.now().add(const Duration(days: 30));
  String? _selectedSlotTime;
  bool _onWaitlist = false;
  bool _isWaitlistLoading = false;

  static const _weekdays = [
    'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY',
    'FRIDAY', 'SATURDAY', 'SUNDAY',
  ];

  @override
  void initState() {
    super.initState();
    _selectedSlotTime = _doctorController.selectedSlot.value.isEmpty
        ? null
        : _doctorController.selectedSlot.value;

    ever(_doctorController.doctorProfile, (_) {
      if (!mounted) return;
      _ensureOpenDaySelected();
      setState(() {});
    });

    if (_doctorController.doctorProfile.value == null) {
      _doctorController.fetchDoctorProfile().then((_) {
        if (!mounted) return;
        _ensureOpenDaySelected();
        _fetchSlots(_selectedDate);
      });
    } else {
      _ensureOpenDaySelected();
      _fetchSlots(_selectedDate);
    }
  }

  void _ensureOpenDaySelected() {
    if (_isDoctorOpenOn(_selectedDate)) return;
    for (var i = 0; i < 14; i++) {
      final date = _firstDay.add(Duration(days: i));
      if (_isDoctorOpenOn(date)) {
        setState(() => _selectedDate = date);
        return;
      }
    }
  }

  String _dayOfWeek(DateTime date) => _weekdays[date.weekday - 1];

  bool _isDoctorOpenOn(DateTime date) {
    final availability =
        _doctorController.doctorProfile.value?.doctorProfile?.availability ??
            [];
    if (availability.isEmpty) return true;
    final day = _dayOfWeek(date);
    return availability.any((a) => a.dayOfWeek == day && a.isActive);
  }

  String _slotTimeKey(dynamic time) => time?.toString() ?? '';

  void _selectSlot(String time) {
    setState(() => _selectedSlotTime = time);
    _doctorController.selectSlot(time);
  }

  void _onDateSelected(DateTime date) {
    if (!_isDoctorOpenOn(date)) return;
    setState(() {
      _selectedDate = date;
      _selectedSlotTime = null;
    });
    _doctorController.selectedSlot.value = '';
    _fetchSlots(date);
  }

  String _formattedDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  Future<void> _fetchSlots(DateTime date) async {
    final formatted = _formattedDate(date);
    await _doctorController.fetchAvailableSlots(formatted);
    await _checkWaitlist(formatted);
  }

  Future<void> _checkWaitlist(String date) async {
    setState(() => _isWaitlistLoading = true);
    try {
      final res = await _waitlistRepository.getStatus(date);
      final data = res['data'] as Map<String, dynamic>? ?? {};
      if (mounted) setState(() => _onWaitlist = data['onWaitlist'] == true);
    } catch (_) {
      if (mounted) setState(() => _onWaitlist = false);
    } finally {
      if (mounted) setState(() => _isWaitlistLoading = false);
    }
  }

  bool _showWaitlist(List<Map<String, dynamic>> slots, bool loading) {
    if (loading || !_isDoctorOpenOn(_selectedDate)) return false;
    if (slots.isEmpty) return true;
    return slots.every((s) => s['available'] != true);
  }

  Future<void> _joinWaitlist() async {
    final date = _formattedDate(_selectedDate);
    setState(() => _isWaitlistLoading = true);
    try {
      await _waitlistRepository.join(date);
      if (mounted) setState(() => _onWaitlist = true);
      Get.snackbar(
        'On Waitlist',
        'We will notify you if a slot opens on this date.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar('Error', 'Could not join waitlist.', snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) setState(() => _isWaitlistLoading = false);
    }
  }

  Future<void> _leaveWaitlist() async {
    final date = _formattedDate(_selectedDate);
    setState(() => _isWaitlistLoading = true);
    try {
      await _waitlistRepository.leave(date);
      if (mounted) setState(() => _onWaitlist = false);
      Get.snackbar('Removed', 'You left the waitlist for this date.', snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('Error', 'Could not leave waitlist.', snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) setState(() => _isWaitlistLoading = false);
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
          onTap: () => Get.back(),
          child: const Icon(
            AppIcons.back,
            color: AppColors.dark,
            size: 20,
          ),
        ),
        title: Text(
          'Pick a Time Slot',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
      ),
      body: Column(
        children: [
          // Calendar
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select Date',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 12),
                _buildDatePicker(),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Time slots
          Expanded(
            child: Container(
              color: AppColors.white,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Available Slots',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(child: _buildSlots()),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildDatePicker() {
    final days = List.generate(14, (i) {
      return _firstDay.add(Duration(days: i));
    });

    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: days.length,
        itemBuilder: (context, index) {
          final date = days[index];
          final isOpen = _isDoctorOpenOn(date);
          final isSelected =
              DateFormat('yyyy-MM-dd').format(date) ==
              DateFormat('yyyy-MM-dd').format(_selectedDate);

          return GestureDetector(
            onTap: isOpen ? () => _onDateSelected(date) : null,
            child: Opacity(
              opacity: isOpen ? 1 : 0.4,
              child: Container(
                width: 56,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary
                      : isOpen
                          ? AppColors.background
                          : AppColors.border.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary
                        : isOpen
                            ? AppColors.border
                            : AppColors.textHint.withOpacity(0.4),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      DateFormat('EEE').format(date),
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: isSelected
                            ? AppColors.white.withOpacity(0.8)
                            : isOpen
                                ? AppColors.textSecondary
                                : AppColors.textHint,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('d').format(date),
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? AppColors.white
                            : isOpen
                                ? AppColors.dark
                                : AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSlots() {
    return Obx(() {
      if (_doctorController.isSlotsLoading.value) {
        return const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        );
      }

      final slots = _doctorController.availableSlots;

      if (slots.isEmpty) {
        final isClosed = !_isDoctorOpenOn(_selectedDate);
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isClosed ? AppIcons.eventBusy : AppIcons.calendar,
                  size: 48,
                  color: AppColors.textHint,
                ),
                const SizedBox(height: 12),
                Text(
                  isClosed
                      ? 'Doctor is not available\non this day'
                      : 'All slots are booked\nfor this day',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                if (!isClosed) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Join the waitlist below and we will notify you if a cancellation opens up.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textHint,
                      height: 1.45,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }

      return GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 2.2,
        ),
        itemCount: slots.length,
        itemBuilder: (context, index) {
          final slot = slots[index];
          final slotTime = _slotTimeKey(slot['time']);
          final time = DateTime.parse(slotTime);
          final isAvailable = slot['available'] as bool;
          final isSelected = _selectedSlotTime == slotTime;

          return GestureDetector(
            onTap: isAvailable ? () => _selectSlot(slotTime) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.success
                    : isAvailable
                        ? AppColors.white
                        : AppColors.border.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primaryDark
                      : isAvailable
                          ? AppColors.border
                          : Colors.transparent,
                  width: isSelected ? 2 : 1,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.success.withOpacity(0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isSelected)
                    const Icon(
                      AppIcons.success,
                      size: 14,
                      color: AppColors.white,
                    ),
                  if (isSelected) const SizedBox(height: 2),
                  Text(
                    DateFormat('hh:mm a').format(time),
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? AppColors.white
                          : isAvailable
                              ? AppColors.dark
                              : AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    });
  }

  Widget _buildBottomBar() {
    return Obx(() {
      final slots = _doctorController.availableSlots;
      final loading = _doctorController.isSlotsLoading.value;
      final showWaitlist = _showWaitlist(slots, loading);
      final hasSlot = _selectedSlotTime != null;

      VoidCallback? onPressed;
      String label;
      Color bg = AppColors.primary;
      Color fg = AppColors.white;

      if (hasSlot) {
        onPressed = () => Get.toNamed(AppRoutes.triageForm);
        label =
            'Continue · ${DateFormat('hh:mm a').format(DateTime.parse(_selectedSlotTime!))}';
      } else if (showWaitlist) {
        if (_isWaitlistLoading) {
          onPressed = null;
          label = _onWaitlist ? 'Leaving waitlist...' : 'Joining waitlist...';
        } else if (_onWaitlist) {
          onPressed = _leaveWaitlist;
          label = 'Leave Waitlist';
          bg = AppColors.white;
          fg = AppColors.dark;
        } else {
          onPressed = _joinWaitlist;
          label = 'Join Waitlist for ${DateFormat('MMM d').format(_selectedDate)}';
        }
      } else {
        onPressed = null;
        label = loading ? 'Loading slots...' : 'Select a time slot';
      }

      return Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showWaitlist && !hasSlot) ...[
              Text(
                _onWaitlist
                    ? 'You are on the waitlist. We will notify you when a slot opens.'
                    : 'No open slots — join the waitlist to get notified.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
            ],
            ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: bg,
                foregroundColor: fg,
                minimumSize: const Size(double.infinity, 54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: _onWaitlist && showWaitlist && !hasSlot
                      ? const BorderSide(color: AppColors.border)
                      : BorderSide.none,
                ),
                disabledBackgroundColor: AppColors.border,
              ),
              child: _isWaitlistLoading && showWaitlist && !hasSlot
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.primary,
                      ),
                    )
                  : Text(
                      label,
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ],
        ),
      );
    });
  }
}

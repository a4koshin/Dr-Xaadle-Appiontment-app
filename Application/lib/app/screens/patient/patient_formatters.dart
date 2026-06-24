import 'package:intl/intl.dart';

/// Shared date/time formatting for patient screens.
String formatAppointmentDateTime(DateTime dateTime) {
  return DateFormat('EEE, MMM d • HH:mm').format(dateTime);
}

String formatShortDate(DateTime dateTime) {
  return DateFormat('MMM d, yyyy').format(dateTime);
}

String formatSlotTime(String isoTime) {
  final dateTime = DateTime.parse(isoTime).toLocal();
  return DateFormat('HH:mm').format(dateTime);
}

String formatCountdown(int milliseconds) {
  if (milliseconds <= 0) {
    return 'Starting now';
  }

  final totalMinutes = milliseconds ~/ (1000 * 60);
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;

  if (hours > 0) {
    return '${hours}h ${minutes}m';
  }
  return '${minutes}m';
}

String toApiDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String formatGreetingDate(DateTime date) {
  return DateFormat('EEEE, MMM d').format(date);
}

String formatHeroDate(DateTime dateTime) {
  return DateFormat('EEEE, MMM d').format(dateTime);
}

String formatHeroTime(DateTime dateTime) {
  return DateFormat('hh:mm a').format(dateTime);
}

String formatSlotTimeAmPm(String isoTime) {
  final dateTime = DateTime.parse(isoTime).toLocal();
  return DateFormat('h:mm a').format(dateTime);
}

String formatMonthYearLabel(DateTime date) {
  return DateFormat('MMMM yyyy').format(date).toUpperCase();
}

String formatDateCarouselDay(DateTime date) {
  return DateFormat('EEE').format(date);
}

String formatDateCarouselSubLabel(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(date.year, date.month, date.day);

  if (target == today) {
    return 'Today';
  }
  if (target == today.add(const Duration(days: 1))) {
    return 'Tomorrow';
  }
  return DateFormat('MMM').format(date);
}

String formatCountdownLong(int? milliseconds) {
  if (milliseconds == null || milliseconds <= 0) {
    return 'Starting now';
  }

  final totalHours = milliseconds ~/ (1000 * 60 * 60);
  final days = totalHours ~/ 24;
  final hours = totalHours % 24;

  if (days > 0) {
    return '$days days $hours hrs';
  }
  if (hours > 0) {
    final minutes = (milliseconds ~/ (1000 * 60)) % 60;
    return '$hours hrs $minutes min';
  }

  return formatCountdown(milliseconds);
}

String formatCountdownShort(int? milliseconds) {
  if (milliseconds == null || milliseconds <= 0) {
    return 'now';
  }

  final totalMinutes = (milliseconds / (1000 * 60)).ceil();
  if (totalMinutes < 60) {
    return 'in $totalMinutes min';
  }

  final hours = (totalMinutes / 60).ceil();
  return 'in $hours hr';
}

String initialsFromName(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) {
    return '?';
  }
  if (parts.length == 1) {
    final word = parts.first;
    return word.length >= 2
        ? word.substring(0, 2).toUpperCase()
        : word.toUpperCase();
  }
  return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
}

String formatVisitDate(DateTime dateTime) {
  return DateFormat('MMM d').format(dateTime);
}

String formatBookingBadgeMonth(DateTime dateTime) {
  return DateFormat('MMM').format(dateTime).toUpperCase();
}

String formatBookingBadgeDay(DateTime dateTime) {
  return DateFormat('d').format(dateTime);
}

String formatBookingTimeRow(DateTime dateTime) {
  return '${DateFormat('h:mm a').format(dateTime)} • ${DateFormat('EEE').format(dateTime)}';
}

String formatReviewDate(DateTime dateTime) {
  return DateFormat('EEEE, MMMM d').format(dateTime);
}

String formatMoney(double amount) {
  if (amount == amount.roundToDouble()) {
    return '\$${amount.toInt()}';
  }
  return '\$${amount.toStringAsFixed(2)}';
}

String formatMoneyFixed(double amount) {
  return '\$${amount.toStringAsFixed(2)}';
}

String formatScheduleDayLabel(DateTime dateTime) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(dateTime.year, dateTime.month, dateTime.day);

  if (target == today) {
    return 'Today';
  }
  if (target == today.add(const Duration(days: 1))) {
    return 'Tomorrow';
  }
  return DateFormat('MMM d').format(dateTime);
}

String formatStatusLabel(String status) {
  if (status == 'APPROVED') return 'Approved';
  if (status == 'PENDING') return 'Pending';
  if (status == 'COMPLETED') return 'Completed';
  if (status == 'DECLINED') return 'Declined';
  if (status == 'CANCELLED') return 'Cancelled';
  return status;
}

String formatPatientDisplayId(String userId) {
  final suffix = userId.length > 5
      ? userId.substring(userId.length - 5).toUpperCase()
      : userId.toUpperCase();
  return 'PT-$suffix';
}

String formatPrescriptionDisplayId(String prescriptionId) {
  final suffix = prescriptionId.length > 4
      ? prescriptionId.substring(prescriptionId.length - 4).toUpperCase()
      : prescriptionId.toUpperCase();
  return 'RX-$suffix';
}

String formatProfileMetaLine({
  int? age,
  required String phone,
}) {
  final parts = <String>[];
  if (age != null) {
    parts.add('$age');
  }
  if (phone.isNotEmpty) {
    parts.add(phone);
  }
  if (parts.isEmpty) {
    return 'Patient account';
  }
  return parts.join(' • ');
}

String formatNotificationRelativeTime(DateTime dateTime) {
  final diff = DateTime.now().difference(dateTime);
  if (diff.inMinutes < 1) {
    return 'Now';
  }
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes}m';
  }
  if (diff.inHours < 24) {
    return '${diff.inHours}h';
  }
  if (diff.inDays < 7) {
    return '${diff.inDays}d';
  }
  if (diff.inDays < 30) {
    return '${diff.inDays ~/ 7}w';
  }
  if (diff.inDays < 365) {
    return '${diff.inDays ~/ 30}mo';
  }
  return '${diff.inDays ~/ 365}y';
}

String phoneLocalPart(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('252') && digits.length > 3) {
    return digits.substring(3);
  }
  if (digits.startsWith('0') && digits.length > 1) {
    return digits.substring(1);
  }
  return digits;
}

String normalizePhoneNumber(String input) {
  final digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('252')) {
    return digits;
  }
  if (digits.startsWith('0')) {
    return '252${digits.substring(1)}';
  }
  return '252$digits';
}

String formatDisplayPhone(String phone) {
  final local = phoneLocalPart(phone);
  if (local.length >= 9) {
    return '+252 ${local.substring(0, 3)} ${local.substring(3, 6)} ${local.substring(6)}';
  }
  if (local.isEmpty) {
    return '+252';
  }
  return '+252 $local';
}

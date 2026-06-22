import 'package:intl/intl.dart';

/// Shared date/time formatting for patient screens.
String formatAppointmentDateTime(DateTime dateTime) {
  return DateFormat('EEE, MMM d • HH:mm').format(dateTime);
}

String formatShortDate(DateTime dateTime) {
  return DateFormat('MMM d, yyyy').format(dateTime);
}

String formatSlotTime(String isoTime) {
  final dateTime = DateTime.parse(isoTime);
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

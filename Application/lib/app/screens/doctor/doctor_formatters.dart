import 'package:flutter/material.dart';

import '../../models/enums/day_of_week.dart';

String dayOfWeekLabel(DayOfWeek day) {
  if (day == DayOfWeek.monday) return 'Monday';
  if (day == DayOfWeek.tuesday) return 'Tuesday';
  if (day == DayOfWeek.wednesday) return 'Wednesday';
  if (day == DayOfWeek.thursday) return 'Thursday';
  if (day == DayOfWeek.friday) return 'Friday';
  if (day == DayOfWeek.saturday) return 'Saturday';
  return 'Sunday';
}

List<DayOfWeek> allDaysOfWeek() {
  return [
    DayOfWeek.monday,
    DayOfWeek.tuesday,
    DayOfWeek.wednesday,
    DayOfWeek.thursday,
    DayOfWeek.friday,
    DayOfWeek.saturday,
    DayOfWeek.sunday,
  ];
}

String formatTimeOfDay(TimeOfDay time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

TimeOfDay parseTimeString(String value) {
  final parts = value.split(':');
  if (parts.length < 2) {
    return const TimeOfDay(hour: 9, minute: 0);
  }

  final hour = int.tryParse(parts[0]) ?? 9;
  final minute = int.tryParse(parts[1]) ?? 0;
  return TimeOfDay(hour: hour, minute: minute);
}

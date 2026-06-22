enum DayOfWeek {
  monday,
  tuesday,
  wednesday,
  thursday,
  friday,
  saturday,
  sunday;

  String get value {
    if (this == DayOfWeek.monday) return 'MONDAY';
    if (this == DayOfWeek.tuesday) return 'TUESDAY';
    if (this == DayOfWeek.wednesday) return 'WEDNESDAY';
    if (this == DayOfWeek.thursday) return 'THURSDAY';
    if (this == DayOfWeek.friday) return 'FRIDAY';
    if (this == DayOfWeek.saturday) return 'SATURDAY';
    return 'SUNDAY';
  }

  static DayOfWeek fromString(String value) {
    if (value == 'TUESDAY') return DayOfWeek.tuesday;
    if (value == 'WEDNESDAY') return DayOfWeek.wednesday;
    if (value == 'THURSDAY') return DayOfWeek.thursday;
    if (value == 'FRIDAY') return DayOfWeek.friday;
    if (value == 'SATURDAY') return DayOfWeek.saturday;
    if (value == 'SUNDAY') return DayOfWeek.sunday;
    return DayOfWeek.monday;
  }
}

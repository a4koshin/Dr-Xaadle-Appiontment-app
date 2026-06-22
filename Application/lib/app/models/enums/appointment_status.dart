enum AppointmentStatus {
  pending,
  approved,
  declined,
  completed,
  cancelled;

  String get value {
    if (this == AppointmentStatus.pending) return 'PENDING';
    if (this == AppointmentStatus.approved) return 'APPROVED';
    if (this == AppointmentStatus.declined) return 'DECLINED';
    if (this == AppointmentStatus.completed) return 'COMPLETED';
    return 'CANCELLED';
  }

  static AppointmentStatus fromString(String value) {
    if (value == 'APPROVED') return AppointmentStatus.approved;
    if (value == 'DECLINED') return AppointmentStatus.declined;
    if (value == 'COMPLETED') return AppointmentStatus.completed;
    if (value == 'CANCELLED') return AppointmentStatus.cancelled;
    return AppointmentStatus.pending;
  }
}

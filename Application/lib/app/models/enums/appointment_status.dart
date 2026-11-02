enum AppointmentStatus {
  pendingPayment,
  pending,
  approved,
  declined,
  completed,
  cancelled,
  expired;

  String get value {
    if (this == AppointmentStatus.pendingPayment) return 'PENDING_PAYMENT';
    if (this == AppointmentStatus.pending) return 'PENDING';
    if (this == AppointmentStatus.approved) return 'APPROVED';
    if (this == AppointmentStatus.declined) return 'DECLINED';
    if (this == AppointmentStatus.completed) return 'COMPLETED';
    if (this == AppointmentStatus.expired) return 'EXPIRED';
    return 'CANCELLED';
  }

  static AppointmentStatus fromString(String value) {
    if (value == 'PENDING_PAYMENT') return AppointmentStatus.pendingPayment;
    if (value == 'APPROVED') return AppointmentStatus.approved;
    if (value == 'DECLINED') return AppointmentStatus.declined;
    if (value == 'COMPLETED') return AppointmentStatus.completed;
    if (value == 'CANCELLED') return AppointmentStatus.cancelled;
    if (value == 'EXPIRED') return AppointmentStatus.expired;
    return AppointmentStatus.pending;
  }
}

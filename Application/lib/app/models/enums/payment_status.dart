enum PaymentStatus {
  pending,
  success,
  failed,
  cancelled,
  expired,
  refunded;

  String get value {
    if (this == PaymentStatus.pending) return 'PENDING';
    if (this == PaymentStatus.success) return 'SUCCESS';
    if (this == PaymentStatus.failed) return 'FAILED';
    if (this == PaymentStatus.cancelled) return 'CANCELLED';
    if (this == PaymentStatus.expired) return 'EXPIRED';
    return 'REFUNDED';
  }

  static PaymentStatus fromString(String value) {
    if (value == 'SUCCESS') return PaymentStatus.success;
    if (value == 'FAILED') return PaymentStatus.failed;
    if (value == 'CANCELLED') return PaymentStatus.cancelled;
    if (value == 'EXPIRED') return PaymentStatus.expired;
    if (value == 'REFUNDED') return PaymentStatus.refunded;
    return PaymentStatus.pending;
  }
}

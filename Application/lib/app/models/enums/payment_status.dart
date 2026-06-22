enum PaymentStatus {
  pending,
  success,
  failed,
  refunded;

  String get value {
    if (this == PaymentStatus.pending) return 'PENDING';
    if (this == PaymentStatus.success) return 'SUCCESS';
    if (this == PaymentStatus.failed) return 'FAILED';
    return 'REFUNDED';
  }

  static PaymentStatus fromString(String value) {
    if (value == 'SUCCESS') return PaymentStatus.success;
    if (value == 'FAILED') return PaymentStatus.failed;
    if (value == 'REFUNDED') return PaymentStatus.refunded;
    return PaymentStatus.pending;
  }
}

enum PaymentMethod {
  evcPlus,
  eDahab;

  String get value {
    if (this == PaymentMethod.evcPlus) return 'EVC_PLUS';
    return 'E_DAHAB';
  }

  static PaymentMethod fromString(String value) {
    if (value == 'E_DAHAB') return PaymentMethod.eDahab;
    return PaymentMethod.evcPlus;
  }
}

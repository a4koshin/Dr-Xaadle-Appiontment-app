class PaymentModel {
  final String id;
  final String appointmentId;
  final double amount;
  final String method;
  final String status;
  final String phone;
  final String? transactionId;
  final String reference;
  final DateTime? paidAt;

  PaymentModel({
    required this.id,
    required this.appointmentId,
    required this.amount,
    required this.method,
    required this.status,
    required this.phone,
    this.transactionId,
    required this.reference,
    this.paidAt,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: json['id'],
      appointmentId: json['appointmentId'],
      amount: (json['amount'] ?? 0).toDouble(),
      method: json['method'],
      status: json['status'],
      phone: json['phone'],
      transactionId: json['transactionId'],
      reference: json['reference'],
      paidAt: json['paidAt'] != null ? DateTime.parse(json['paidAt']) : null,
    );
  }

  bool get isSuccess => status == 'SUCCESS';
  bool get isPending => status == 'PENDING';
  bool get isFailed => status == 'FAILED';
}
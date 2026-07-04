import 'enums/payment_method.dart';
import 'enums/payment_status.dart';
import 'json_utils.dart';

class PaymentModel {
  const PaymentModel({
    required this.id,
    required this.appointmentId,
    required this.patientId,
    required this.amount,
    required this.method,
    required this.status,
    required this.phone,
    required this.reference,
    this.transactionId,
    this.paidAt,
    this.createdAt,
    this.updatedAt,
    this.appointmentScheduledAt,
    this.appointmentSymptoms,
  });

  final String id;
  final String appointmentId;
  final String patientId;
  final double amount;
  final PaymentMethod method;
  final PaymentStatus status;
  final String phone;
  final String reference;
  final String? transactionId;
  final DateTime? paidAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? appointmentScheduledAt;
  final String? appointmentSymptoms;

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    DateTime? appointmentScheduledAt;
    String? appointmentSymptoms;
    final appointmentJson = json['appointment'];
    if (appointmentJson is Map<String, dynamic>) {
      appointmentScheduledAt = parseDateTimeOrNull(
        appointmentJson['scheduledAt'],
      );
      appointmentSymptoms = parseStringOrNull(appointmentJson['symptoms']);
    }

    return PaymentModel(
      id: json['id'] as String,
      appointmentId: json['appointmentId'] as String,
      patientId: json['patientId'] as String,
      amount: parseDouble(json['amount']),
      method: PaymentMethod.fromString(json['method'] as String),
      status: PaymentStatus.fromString(json['status'] as String),
      phone: json['phone'] as String,
      reference: json['reference'] as String,
      transactionId: parseStringOrNull(json['transactionId']),
      paidAt: parseDateTimeOrNull(json['paidAt']),
      createdAt: parseDateTimeOrNull(json['createdAt']),
      updatedAt: parseDateTimeOrNull(json['updatedAt']),
      appointmentScheduledAt: appointmentScheduledAt,
      appointmentSymptoms: appointmentSymptoms,
    );
  }
}

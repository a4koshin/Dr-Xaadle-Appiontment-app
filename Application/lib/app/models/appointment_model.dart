import 'appointment_patient_model.dart';
import 'enums/appointment_status.dart';
import 'json_utils.dart';
import 'payment_model.dart';
import 'prescription_model.dart';

class AppointmentModel {
  const AppointmentModel({
    required this.id,
    required this.patientId,
    required this.scheduledAt,
    required this.slotDuration,
    required this.status,
    required this.symptoms,
    required this.severity,
    required this.duration,
    required this.agoraChannel,
    this.notes,
    this.reminded1h,
    this.reminded15m,
    this.completedAt,
    this.createdAt,
    this.updatedAt,
    this.patient,
    this.payment,
    this.prescription,
    this.reviewId,
    this.cancellationReason,
    this.canPlaceAvCall,
    this.reservationExpiresAt,
    this.consultationFee,
    this.queueNumber,
  });

  final String id;
  final String patientId;
  final DateTime scheduledAt;
  final int slotDuration;
  final AppointmentStatus status;
  final String symptoms;
  final int severity;
  final String duration;
  final String agoraChannel;
  final String? notes;
  final DateTime? reminded1h;
  final DateTime? reminded15m;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final AppointmentPatientModel? patient;
  final PaymentModel? payment;
  final PrescriptionModel? prescription;
  final String? reviewId;
  final String? cancellationReason;
  final bool? canPlaceAvCall;
  final DateTime? reservationExpiresAt;
  final double? consultationFee;
  /// Daily clinic queue number for the visit day.
  final int? queueNumber;

  factory AppointmentModel.fromJson(Map<String, dynamic> json) {
    AppointmentPatientModel? patient;
    final patientJson = json['patient'];
    if (patientJson is Map<String, dynamic>) {
      patient = AppointmentPatientModel.fromJson(patientJson);
    }

    PaymentModel? payment;
    final paymentJson = json['payment'];
    if (paymentJson is Map<String, dynamic>) {
      payment = PaymentModel.fromJson(paymentJson);
    }

    PrescriptionModel? prescription;
    final prescriptionJson = json['prescription'];
    if (prescriptionJson is Map<String, dynamic>) {
      prescription = PrescriptionModel.fromJson(prescriptionJson);
    }

    String? reviewId;
    final reviewJson = json['review'];
    if (reviewJson is Map<String, dynamic>) {
      reviewId = reviewJson['id'] as String?;
    }

    return AppointmentModel(
      id: json['id'] as String,
      patientId: json['patientId'] as String,
      scheduledAt: parseDateTime(json['scheduledAt']),
      slotDuration: parseInt(json['slotDuration']),
      status: AppointmentStatus.fromString(json['status'] as String),
      symptoms: json['symptoms'] as String,
      severity: parseInt(json['severity']),
      duration: json['duration'] as String,
      agoraChannel: json['agoraChannel'] as String,
      notes: parseStringOrNull(json['notes']),
      reminded1h: parseDateTimeOrNull(json['reminded1h']),
      reminded15m: parseDateTimeOrNull(json['reminded15m']),
      completedAt: parseDateTimeOrNull(json['completedAt']),
      createdAt: parseDateTimeOrNull(json['createdAt']),
      updatedAt: parseDateTimeOrNull(json['updatedAt']),
      patient: patient,
      payment: payment,
      prescription: prescription,
      reviewId: reviewId,
      cancellationReason: parseStringOrNull(json['cancellationReason']),
      canPlaceAvCall: json['canPlaceAvCall'] is bool
          ? json['canPlaceAvCall'] as bool
          : null,
      reservationExpiresAt: parseDateTimeOrNull(json['reservationExpiresAt']),
      consultationFee: json['consultationFee'] is num
          ? (json['consultationFee'] as num).toDouble()
          : null,
      queueNumber: json['queueNumber'] is num
          ? (json['queueNumber'] as num).toInt()
          : null,
    );
  }
}

import 'package:frontend/data/models/paymentModel.dart';
import 'package:frontend/data/models/prescriptionModel.dart';
import 'package:frontend/data/models/callSessionModel.dart';

class AppointmentModel {
  final String id;
  final String patientId;
  final DateTime scheduledAt;
  final int slotDuration;
  final String status;
  final String symptoms;
  final int severity;
  final String duration;
  final String? notes;
  final String agoraChannel;
  final DateTime createdAt;
  final PaymentModel? payment;
  final PrescriptionModel? prescription;
  final PatientMinimal? patient;
  final CallSessionModel? callSession;
  final bool hasReview;

  AppointmentModel({
    required this.id,
    required this.patientId,
    required this.scheduledAt,
    required this.slotDuration,
    required this.status,
    required this.symptoms,
    required this.severity,
    required this.duration,
    this.notes,
    required this.agoraChannel,
    required this.createdAt,
    this.payment,
    this.prescription,
    this.patient,
    this.callSession,
    this.hasReview = false,
  });

  factory AppointmentModel.fromJson(Map<String, dynamic> json) {
    return AppointmentModel(
      id: json['id'],
      patientId: json['patientId'],
      scheduledAt: DateTime.parse(json['scheduledAt']),
      slotDuration: json['slotDuration'] ?? 30,
      status: json['status'],
      symptoms: json['symptoms'],
      severity: json['severity'],
      duration: json['duration'],
      notes: json['notes'],
      agoraChannel: json['agoraChannel'],
      createdAt: DateTime.parse(json['createdAt']),
      payment: json['payment'] != null
          ? PaymentModel.fromJson(json['payment'])
          : null,
      prescription: json['prescription'] != null
          ? PrescriptionModel.fromJson(json['prescription'])
          : null,
      patient: json['patient'] != null
          ? PatientMinimal.fromJson(json['patient'])
          : null,
      callSession: json['callSession'] != null
          ? CallSessionModel.fromJson(json['callSession'])
          : null,
      hasReview: json['review'] != null,
    );
  }

  bool get isPending => status == 'PENDING';
  bool get isApproved => status == 'APPROVED';
  bool get isCompleted => status == 'COMPLETED';
  bool get isDeclined => status == 'DECLINED';
  bool get isCancelled => status == 'CANCELLED';

  Duration get countdown => scheduledAt.difference(DateTime.now());
  bool get isUpcoming => isApproved && !countdown.isNegative;
}

class PatientMinimal {
  final String id;
  final String fullName;
  final String phone;

  PatientMinimal({
    required this.id,
    required this.fullName,
    required this.phone,
  });

  factory PatientMinimal.fromJson(Map<String, dynamic> json) {
    return PatientMinimal(
      id: json['id'],
      fullName: json['fullName'],
      phone: json['phone'],
    );
  }
}

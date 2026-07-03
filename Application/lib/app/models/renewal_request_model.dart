import 'appointment_patient_model.dart';
import 'json_utils.dart';
import 'prescription_model.dart';

enum RenewalStatus {
  pending,
  approved,
  declined;

  String get value {
    if (this == RenewalStatus.approved) return 'APPROVED';
    if (this == RenewalStatus.declined) return 'DECLINED';
    return 'PENDING';
  }

  static RenewalStatus fromString(String value) {
    if (value == 'APPROVED') return RenewalStatus.approved;
    if (value == 'DECLINED') return RenewalStatus.declined;
    return RenewalStatus.pending;
  }
}

class RenewalRequestModel {
  const RenewalRequestModel({
    required this.id,
    required this.sourcePrescriptionId,
    required this.status,
    required this.sourcePrescription,
    this.patientNote,
    this.doctorNote,
    this.renewedAppointmentId,
    this.createdAt,
    this.patient,
  });

  final String id;
  final String sourcePrescriptionId;
  final RenewalStatus status;
  final PrescriptionModel sourcePrescription;
  final String? patientNote;
  final String? doctorNote;
  final String? renewedAppointmentId;
  final DateTime? createdAt;
  final AppointmentPatientModel? patient;

  factory RenewalRequestModel.fromJson(Map<String, dynamic> json) {
    AppointmentPatientModel? patient;
    final patientJson = json['patient'];
    if (patientJson is Map<String, dynamic>) {
      patient = AppointmentPatientModel.fromJson(patientJson);
    }

    return RenewalRequestModel(
      id: json['id'] as String,
      sourcePrescriptionId: json['sourcePrescriptionId'] as String,
      status: RenewalStatus.fromString(json['status'] as String),
      sourcePrescription: PrescriptionModel.fromJson(
        json['sourcePrescription'] as Map<String, dynamic>,
      ),
      patientNote: parseStringOrNull(json['patientNote']),
      doctorNote: parseStringOrNull(json['doctorNote']),
      renewedAppointmentId: parseStringOrNull(json['renewedAppointmentId']),
      createdAt: parseDateTimeOrNull(json['createdAt']),
      patient: patient,
    );
  }
}

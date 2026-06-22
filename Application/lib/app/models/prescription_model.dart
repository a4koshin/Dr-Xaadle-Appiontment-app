import 'json_utils.dart';
import 'medication_model.dart';

class PrescriptionModel {
  const PrescriptionModel({
    required this.id,
    required this.appointmentId,
    required this.diagnosis,
    required this.medications,
    this.instructions,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String appointmentId;
  final String diagnosis;
  final String? instructions;
  final List<MedicationModel> medications;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory PrescriptionModel.fromJson(Map<String, dynamic> json) {
    final medications = <MedicationModel>[];
    final medicationsJson = json['medications'];
    if (medicationsJson is List) {
      for (final item in medicationsJson) {
        if (item is Map<String, dynamic>) {
          medications.add(MedicationModel.fromJson(item));
        }
      }
    }

    return PrescriptionModel(
      id: json['id'] as String,
      appointmentId: json['appointmentId'] as String,
      diagnosis: json['diagnosis'] as String,
      instructions: parseStringOrNull(json['instructions']),
      medications: medications,
      createdAt: parseDateTimeOrNull(json['createdAt']),
      updatedAt: parseDateTimeOrNull(json['updatedAt']),
    );
  }
}

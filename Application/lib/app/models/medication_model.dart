import 'json_utils.dart';

class MedicationModel {
  const MedicationModel({
    required this.id,
    required this.prescriptionId,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.duration,
    this.notes,
  });

  final String id;
  final String prescriptionId;
  final String name;
  final String dosage;
  final String frequency;
  final String duration;
  final String? notes;

  factory MedicationModel.fromJson(Map<String, dynamic> json) {
    return MedicationModel(
      id: json['id'] as String,
      prescriptionId: json['prescriptionId'] as String,
      name: json['name'] as String,
      dosage: json['dosage'] as String,
      frequency: json['frequency'] as String,
      duration: json['duration'] as String,
      notes: parseStringOrNull(json['notes']),
    );
  }
}

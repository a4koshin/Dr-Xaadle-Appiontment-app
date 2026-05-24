class PrescriptionModel {
  final String id;
  final String appointmentId;
  final String diagnosis;
  final String? instructions;
  final List<MedicationModel> medications;
  final DateTime createdAt;

  PrescriptionModel({
    required this.id,
    required this.appointmentId,
    required this.diagnosis,
    this.instructions,
    required this.medications,
    required this.createdAt,
  });

  factory PrescriptionModel.fromJson(Map<String, dynamic> json) {
    return PrescriptionModel(
      id: json['id'],
      appointmentId: json['appointmentId'],
      diagnosis: json['diagnosis'],
      instructions: json['instructions'],
      medications: (json['medications'] as List<dynamic>? ?? [])
          .map((e) => MedicationModel.fromJson(e))
          .toList(),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

class MedicationModel {
  final String id;
  final String name;
  final String dosage;
  final String frequency;
  final String duration;
  final String? notes;

  MedicationModel({
    required this.id,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.duration,
    this.notes,
  });

  factory MedicationModel.fromJson(Map<String, dynamic> json) {
    return MedicationModel(
      id: json['id'],
      name: json['name'],
      dosage: json['dosage'],
      frequency: json['frequency'],
      duration: json['duration'],
      notes: json['notes'],
    );
  }
}
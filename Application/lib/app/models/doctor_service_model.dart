import 'json_utils.dart';

class DoctorServiceModel {
  const DoctorServiceModel({
    required this.id,
    required this.doctorId,
    required this.title,
    required this.durationMin,
    this.description,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String doctorId;
  final String title; 
  final int durationMin;
  final String? description;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory DoctorServiceModel.fromJson(Map<String, dynamic> json) {
    return DoctorServiceModel(
      id: json['id'] as String,
      doctorId: json['doctorId'] as String,
      title: json['title'] as String,
      durationMin: parseInt(json['durationMin']),
      description: parseStringOrNull(json['description']),
      createdAt: parseDateTimeOrNull(json['createdAt']),
      updatedAt: parseDateTimeOrNull(json['updatedAt']),
    );
  }
}

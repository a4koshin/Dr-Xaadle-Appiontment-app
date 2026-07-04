import 'json_utils.dart';

class HealthProfileModel {
  const HealthProfileModel({
    required this.id,
    required this.userId,
    this.age,
    this.gender,
    this.bloodType,
    this.weight,
    this.height,
    this.allergies,
    this.chronicConditions,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final int? age;
  final String? gender;
  final String? bloodType;
  final String? weight;
  final String? height;
  final String? allergies;
  final String? chronicConditions;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory HealthProfileModel.fromJson(Map<String, dynamic> json) {
    int? age;
    if (json['age'] != null) {
      age = parseInt(json['age']);
    }

    return HealthProfileModel(
      id: json['id'] as String,
      userId: json['userId'] as String,
      age: age,
      gender: parseStringOrNull(json['gender']),
      bloodType: parseStringOrNull(json['bloodType']),
      weight: parseStringOrNull(json['weight']),
      height: parseStringOrNull(json['height']),
      allergies: parseStringOrNull(json['allergies']),
      chronicConditions: parseStringOrNull(json['chronicConditions']),
      createdAt: parseDateTimeOrNull(json['createdAt']),
      updatedAt: parseDateTimeOrNull(json['updatedAt']),
    );
  }
}

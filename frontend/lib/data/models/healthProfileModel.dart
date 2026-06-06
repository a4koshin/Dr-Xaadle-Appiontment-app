class HealthProfileModel {
  final int? age;
  final String? bloodType;
  final String? allergies;
  final String? chronicConditions;

  HealthProfileModel({
    this.age,
    this.bloodType,
    this.allergies,
    this.chronicConditions,
  });

  factory HealthProfileModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) return HealthProfileModel();
    return HealthProfileModel(
      age: json['age'],
      bloodType: json['bloodType'],
      allergies: json['allergies'],
      chronicConditions: json['chronicConditions'],
    );
  }

  bool get hasData =>
      age != null ||
      (bloodType != null && bloodType!.isNotEmpty) ||
      (allergies != null && allergies!.isNotEmpty) ||
      (chronicConditions != null && chronicConditions!.isNotEmpty);

  String get triageSummary {
    final parts = <String>[];
    if (age != null) parts.add('Age: $age');
    if (bloodType != null && bloodType!.isNotEmpty) {
      parts.add('Blood type: $bloodType');
    }
    if (allergies != null && allergies!.isNotEmpty) {
      parts.add('Allergies: $allergies');
    }
    if (chronicConditions != null && chronicConditions!.isNotEmpty) {
      parts.add('Chronic conditions: $chronicConditions');
    }
    return parts.join('\n');
  }
}

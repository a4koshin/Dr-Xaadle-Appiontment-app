import 'json_utils.dart';

class AppointmentPatientModel {
  const AppointmentPatientModel({
    required this.id,
    required this.fullName,
    this.phone,
    this.fcmToken,
    this.avatarUrl,
    this.age,
  });

  final String id;
  final String fullName;
  final String? phone;
  final String? fcmToken;
  final String? avatarUrl;
  final int? age;

  factory AppointmentPatientModel.fromJson(Map<String, dynamic> json) {
    int? age;
    final healthProfileJson = json['healthProfile'];
    if (healthProfileJson is Map<String, dynamic> &&
        healthProfileJson['age'] != null) {
      age = parseInt(healthProfileJson['age']);
    }

    return AppointmentPatientModel(
      id: json['id'] as String,
      fullName: json['fullName'] as String,
      phone: parseStringOrNull(json['phone']),
      fcmToken: parseStringOrNull(json['fcmToken']),
      avatarUrl: parseStringOrNull(json['avatarUrl']) ??
          parseStringOrNull(json['profileImage']) ??
          parseStringOrNull(json['photoUrl']),
      age: age,
    );
  }
}

import 'json_utils.dart';

class AppointmentPatientModel {
  const AppointmentPatientModel({
    required this.id,
    required this.fullName,
    this.phone,
    this.fcmToken,
  });

  final String id;
  final String fullName;
  final String? phone;
  final String? fcmToken;

  factory AppointmentPatientModel.fromJson(Map<String, dynamic> json) {
    return AppointmentPatientModel(
      id: json['id'] as String,
      fullName: json['fullName'] as String,
      phone: parseStringOrNull(json['phone']),
      fcmToken: parseStringOrNull(json['fcmToken']),
    );
  }
}

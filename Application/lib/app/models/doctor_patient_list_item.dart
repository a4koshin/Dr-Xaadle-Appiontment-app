import 'json_utils.dart';

class DoctorPatientLatestAppointment {
  const DoctorPatientLatestAppointment({
    required this.id,
    required this.scheduledAt,
    required this.status,
  });

  final String id;
  final DateTime scheduledAt;
  final String status;

  factory DoctorPatientLatestAppointment.fromJson(Map<String, dynamic> json) {
    return DoctorPatientLatestAppointment(
      id: json['id'] as String,
      scheduledAt: parseDateTime(json['scheduledAt']),
      status: json['status'] as String,
    );
  }
}

class DoctorPatientListItem {
  const DoctorPatientListItem({
    required this.id,
    required this.fullName,
    required this.visitCount,
    this.phone,
    this.avatarUrl,
    this.age,
    this.latestAppointment,
  });

  final String id;
  final String fullName;
  final String? phone;
  final String? avatarUrl;
  final int? age;
  final int visitCount;
  final DoctorPatientLatestAppointment? latestAppointment;

  factory DoctorPatientListItem.fromJson(Map<String, dynamic> json) {
    DoctorPatientLatestAppointment? latestAppointment;
    final latestJson = json['latestAppointment'];
    if (latestJson is Map<String, dynamic>) {
      latestAppointment = DoctorPatientLatestAppointment.fromJson(latestJson);
    }

    return DoctorPatientListItem(
      id: json['id'] as String,
      fullName: json['fullName'] as String,
      phone: parseStringOrNull(json['phone']),
      avatarUrl: parseStringOrNull(json['avatarUrl']),
      age: json['age'] != null ? parseInt(json['age']) : null,
      visitCount: parseInt(json['visitCount']),
      latestAppointment: latestAppointment,
    );
  }
}

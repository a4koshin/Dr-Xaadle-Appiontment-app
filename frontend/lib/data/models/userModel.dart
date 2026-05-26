class UserModel {
  final String id;
  final String fullName;
  final String phone;
  final String? email;
  final String role;
  final String? fcmToken;
  final DateTime createdAt;
  final DoctorProfileModel? doctorProfile;

  UserModel({
    required this.id,
    required this.fullName,
    required this.phone,
    this.email,
    required this.role,
    this.fcmToken,
    required this.createdAt,
    this.doctorProfile,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      fullName: json['fullName'],
      phone: json['phone'],
      email: json['email'],
      role: json['role'],
      fcmToken: json['fcmToken'],
      createdAt: DateTime.parse(json['createdAt']),
      doctorProfile: json['doctorProfile'] != null
          ? DoctorProfileModel.fromJson(json['doctorProfile'])
          : null,
    );
  }

  bool get isDoctor => role == 'DOCTOR';
  bool get isPatient => role == 'PATIENT';
}

class DoctorProfileModel {
  final String id;
  final String userId;
  final String? bio;
  final String specialization;
  final int experienceYears;
  final double rating;
  final double consultationFee;
  final String? avatarUrl;
  final List<AvailabilityModel> availability;

  DoctorProfileModel({
    required this.id,
    required this.userId,
    this.bio,
    required this.specialization,
    required this.experienceYears,
    required this.rating,
    required this.consultationFee,
    this.avatarUrl,
    this.availability = const [],
  });

  factory DoctorProfileModel.fromJson(Map<String, dynamic> json) {
    return DoctorProfileModel(
      id: json['id'],
      userId: json['userId'],
      bio: json['bio'],
      specialization: json['specialization'],
      experienceYears: json['experienceYears'] ?? 0,
      rating: (json['rating'] ?? 0.0).toDouble(),
      consultationFee: (json['consultationFee'] ?? 5.0).toDouble(),
      avatarUrl: json['avatarUrl'],
      availability: (json['availability'] as List<dynamic>? ?? [])
          .map((e) => AvailabilityModel.fromJson(e))
          .toList(),
    );
  }
}

class AvailabilityModel {
  final String id;
  final String dayOfWeek;
  final String startTime;
  final String endTime;
  final int slotMinutes;
  final bool isActive;

  const AvailabilityModel({
    required this.id,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.slotMinutes,
    required this.isActive,
  });

  factory AvailabilityModel.fromJson(Map<String, dynamic> json) {
    return AvailabilityModel(
      id: json['id'],
      dayOfWeek: json['dayOfWeek'],
      startTime: json['startTime'],
      endTime: json['endTime'],
      slotMinutes: json['slotMinutes'] ?? 30,
      isActive: json['isActive'] ?? true,
    );
  }
}

import '../utils/avatar_url.dart';
import 'doctor_model.dart';
import 'enums/user_role.dart';
import 'json_utils.dart';

class UserModel {
  const UserModel({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.role,
    this.email,
    this.fcmToken,
    this.avatarUrl,
    this.createdAt,
    this.updatedAt,
    this.doctorProfile,
  });

  final String id;
  final String fullName;
  final String phone;
  final UserRole role;
  final String? email;
  final String? fcmToken;
  final String? avatarUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DoctorModel? doctorProfile;

  /// Uploaded photo on the user or doctor profile, whichever is set.
  String? get displayAvatarUrl =>
      firstUploadedAvatar([avatarUrl, doctorProfile?.avatarUrl]);

  factory UserModel.fromJson(Map<String, dynamic> json) {
    DoctorModel? doctorProfile;
    final doctorJson = json['doctorProfile'];
    if (doctorJson is Map<String, dynamic>) {
      doctorProfile = DoctorModel.fromJson(doctorJson);
    }

    return UserModel(
      id: json['id'] as String,
      fullName: json['fullName'] as String,
      phone: json['phone'] as String,
      role: UserRole.fromString(json['role'] as String),
      email: parseStringOrNull(json['email']),
      fcmToken: parseStringOrNull(json['fcmToken']),
      avatarUrl: firstUploadedAvatar([
        parseStringOrNull(json['avatarUrl']),
        doctorProfile?.avatarUrl,
      ]),
      createdAt: parseDateTimeOrNull(json['createdAt']),
      updatedAt: parseDateTimeOrNull(json['updatedAt']),
      doctorProfile: doctorProfile,
    );
  }
}

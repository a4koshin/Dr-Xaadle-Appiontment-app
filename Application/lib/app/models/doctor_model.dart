import '../utils/avatar_url.dart';
import 'availability_model.dart';
import 'doctor_service_model.dart';
import 'json_utils.dart';

class DoctorModel {
  const DoctorModel({
    required this.id,
    required this.userId,
    required this.specialization,
    required this.experienceYears,
    required this.rating,
    required this.consultationFee,
    this.fullName,
    this.bio,
    this.avatarUrl,
    this.isAcceptingConsultations = true,
    this.createdAt,
    this.updatedAt,
    this.availability = const [],
    this.services = const [],
  });

  final String id;
  final String userId;
  final String specialization;
  final int experienceYears;
  final double rating;
  final double consultationFee;
  final String? fullName;
  final String? bio;
  final String? avatarUrl;
  final bool isAcceptingConsultations;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<AvailabilityModel> availability;
  final List<DoctorServiceModel> services;

  factory DoctorModel.fromJson(Map<String, dynamic> json) {
    final availability = <AvailabilityModel>[];
    final availabilityJson = json['availability'];
    if (availabilityJson is List) {
      for (final item in availabilityJson) {
        if (item is Map<String, dynamic>) {
          availability.add(AvailabilityModel.fromJson(item));
        }
      }
    }

    final services = <DoctorServiceModel>[];
    final servicesJson = json['services'];
    if (servicesJson is List) {
      for (final item in servicesJson) {
        if (item is Map<String, dynamic>) {
          services.add(DoctorServiceModel.fromJson(item));
        }
      }
    }

    return DoctorModel(
      id: json['id'] as String,
      userId: json['userId'] as String,
      specialization: json['specialization'] as String,
      experienceYears: parseInt(json['experienceYears']),
      rating: parseDouble(json['rating']),
      consultationFee: parseDouble(json['consultationFee']),
      fullName: parseStringOrNull(json['fullName']) ??
          (json['user'] is Map<String, dynamic>
              ? parseStringOrNull(
                  (json['user'] as Map<String, dynamic>)['fullName'],
                )
              : null),
      bio: parseStringOrNull(json['bio']),
      avatarUrl: firstUploadedAvatar([
        parseStringOrNull(json['avatarUrl']),
        json['user'] is Map<String, dynamic>
            ? parseStringOrNull(
                (json['user'] as Map<String, dynamic>)['avatarUrl'],
              )
            : null,
      ]),
      isAcceptingConsultations: json['isAcceptingConsultations'] != false,
      createdAt: parseDateTimeOrNull(json['createdAt']),
      updatedAt: parseDateTimeOrNull(json['updatedAt']),
      availability: availability,
      services: services,
    );
  }
}

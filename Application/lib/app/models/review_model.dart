import 'json_utils.dart';

class ReviewModel {
  const ReviewModel({
    required this.id,
    required this.patientId,
    required this.doctorProfileId,
    required this.appointmentId,
    required this.rating,
    this.comment,
    this.createdAt,
    this.patientName,
  });

  final String id;
  final String patientId;
  final String doctorProfileId;
  final String appointmentId;
  final int rating;
  final String? comment;
  final DateTime? createdAt;
  final String? patientName;

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    String? patientName;
    final patientJson = json['patient'];
    if (patientJson is Map<String, dynamic>) {
      patientName = patientJson['fullName'] as String?;
    } else {
      patientName = parseStringOrNull(json['patientName']);
    }

    return ReviewModel(
      id: json['id'] as String,
      patientId: json['patientId'] as String,
      doctorProfileId: json['doctorProfileId'] as String,
      appointmentId: json['appointmentId'] as String,
      rating: parseInt(json['rating']),
      comment: parseStringOrNull(json['comment']),
      createdAt: parseDateTimeOrNull(json['createdAt']),
      patientName: patientName,
    );
  }
}

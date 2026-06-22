import 'enums/day_of_week.dart';
import 'json_utils.dart';

class AvailabilityModel {
  const AvailabilityModel({
    required this.id,
    required this.doctorId,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.slotMinutes,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String doctorId;
  final DayOfWeek dayOfWeek;
  final String startTime;
  final String endTime;
  final int slotMinutes;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory AvailabilityModel.fromJson(Map<String, dynamic> json) {
    bool isActive = true;
    if (json['isActive'] != null) {
      isActive = json['isActive'] as bool;
    }

    return AvailabilityModel(
      id: json['id'] as String,
      doctorId: json['doctorId'] as String,
      dayOfWeek: DayOfWeek.fromString(json['dayOfWeek'] as String),
      startTime: json['startTime'] as String,
      endTime: json['endTime'] as String,
      slotMinutes: parseInt(json['slotMinutes']),
      isActive: isActive,
      createdAt: parseDateTimeOrNull(json['createdAt']),
      updatedAt: parseDateTimeOrNull(json['updatedAt']),
    );
  }
}

import 'json_utils.dart';

enum WaitlistStatus {
  waiting,
  notified,
  fulfilled,
  cancelled;

  static WaitlistStatus fromString(String value) {
    if (value == 'NOTIFIED') return WaitlistStatus.notified;
    if (value == 'FULFILLED') return WaitlistStatus.fulfilled;
    if (value == 'CANCELLED') return WaitlistStatus.cancelled;
    return WaitlistStatus.waiting;
  }
}

class WaitlistEntryModel {
  const WaitlistEntryModel({
    required this.id,
    required this.waitDate,
    required this.status,
    this.notes,
    this.notifiedAt,
    this.createdAt,
  });

  final String id;
  final DateTime waitDate;
  final WaitlistStatus status;
  final String? notes;
  final DateTime? notifiedAt;
  final DateTime? createdAt;

  factory WaitlistEntryModel.fromJson(Map<String, dynamic> json) {
    return WaitlistEntryModel(
      id: json['id'] as String,
      waitDate: parseDateTime(json['waitDate']),
      status: WaitlistStatus.fromString(json['status'] as String),
      notes: parseStringOrNull(json['notes']),
      notifiedAt: parseDateTimeOrNull(json['notifiedAt']),
      createdAt: parseDateTimeOrNull(json['createdAt']),
    );
  }
}

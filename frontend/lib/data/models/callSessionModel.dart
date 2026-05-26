class CallSessionModel {
  final String id;
  final String appointmentId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int? durationSec;

  CallSessionModel({
    required this.id,
    required this.appointmentId,
    required this.startedAt,
    this.endedAt,
    this.durationSec,
  });

  factory CallSessionModel.fromJson(Map<String, dynamic> json) {
    return CallSessionModel(
      id: json['id'],
      appointmentId: json['appointmentId'],
      startedAt: DateTime.parse(json['startedAt']),
      endedAt:
          json['endedAt'] != null ? DateTime.parse(json['endedAt']) : null,
      durationSec: json['durationSec'],
    );
  }

  String get durationFormatted {
    if (durationSec == null) return '—';
    final m = durationSec! ~/ 60;
    final s = durationSec! % 60;
    return m > 0 ? '${m}m ${s}s' : '${s}s';
  }
}

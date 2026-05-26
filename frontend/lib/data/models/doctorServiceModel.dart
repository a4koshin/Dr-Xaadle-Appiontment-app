class DoctorServiceModel {
  final String id;
  final String doctorId;
  final String title;
  final String? description;
  final int durationMin;
  final DateTime createdAt;

  DoctorServiceModel({
    required this.id,
    required this.doctorId,
    required this.title,
    this.description,
    required this.durationMin,
    required this.createdAt,
  });

  factory DoctorServiceModel.fromJson(Map<String, dynamic> json) {
    return DoctorServiceModel(
      id: json['id'],
      doctorId: json['doctorId'],
      title: json['title'],
      description: json['description'],
      durationMin: json['durationMin'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

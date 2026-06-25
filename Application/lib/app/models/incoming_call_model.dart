class IncomingCallModel {
  const IncomingCallModel({
    required this.appointmentId,
    required this.doctorName,
    required this.appointmentTime,
    required this.callerId,
  });

  final String appointmentId;
  final String doctorName;
  final String appointmentTime;
  final String callerId;

  factory IncomingCallModel.fromSocket(Map<String, dynamic> data) {
    return IncomingCallModel(
      appointmentId: data['appointmentId'] as String? ?? '',
      doctorName: data['doctorName'] as String? ?? 'Doctor',
      appointmentTime: data['appointmentTime'] as String? ?? '',
      callerId: data['callerId'] as String? ?? '',
    );
  }
}

class IncomingAppNotification {
  const IncomingAppNotification({
    required this.key,
    required this.title,
    required this.body,
    required this.type,
    this.appointmentId,
    this.notificationId,
  });

  final String key;
  final String title;
  final String body;
  final String type;
  final String? appointmentId;
  final String? notificationId;
}

String liveNotificationTitleForType(String type) {
  switch (type) {
    case 'APPOINTMENT_APPROVED':
      return 'Appointment Approved';
    case 'APPOINTMENT_DECLINED':
      return 'Appointment Declined';
    case 'APPOINTMENT_CANCELLED':
      return 'Appointment Cancelled';
    case 'APPOINTMENT_RESCHEDULED':
      return 'Appointment Rescheduled';
    case 'NEW_APPOINTMENT':
      return 'New Appointment';
    case 'PRESCRIPTION_READY':
      return 'Prescription Ready';
    case 'PAYMENT_CONFIRMED':
      return 'Payment Confirmed';
    case 'PAYMENT_REFUNDED':
      return 'Payment Refunded';
    default:
      return 'Notification';
  }
}

String liveNotificationBodyForType(
  String type, {
  String? message,
  String? scheduledAt,
  String? patientName,
}) {
  if (message != null && message.trim().isNotEmpty) {
    return message.trim();
  }
  switch (type) {
    case 'APPOINTMENT_APPROVED':
      if (scheduledAt != null && scheduledAt.isNotEmpty) {
        return 'Your appointment on $scheduledAt has been approved!';
      }
      return 'Your appointment has been approved.';
    case 'APPOINTMENT_DECLINED':
      return 'Your appointment was declined.';
    case 'APPOINTMENT_CANCELLED':
      return 'An appointment was cancelled.';
    case 'APPOINTMENT_RESCHEDULED':
      return 'An appointment was rescheduled.';
    case 'NEW_APPOINTMENT':
      if (patientName != null && patientName.isNotEmpty) {
        return 'New paid appointment from $patientName.';
      }
      return 'You have a new paid appointment request.';
    case 'PRESCRIPTION_READY':
      return 'Your prescription is ready. Open it to view and download.';
    case 'PAYMENT_CONFIRMED':
      return 'Payment confirmed. Waiting for doctor approval.';
    case 'PAYMENT_REFUNDED':
      return 'Your payment has been refunded.';
    default:
      return 'You have a new update.';
  }
}

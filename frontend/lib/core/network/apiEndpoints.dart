class ApiEndpoints {
  // Auth
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String fcmToken = '/auth/fcm-token';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';

  // Doctor
  static const String doctorProfile = '/doctor/profile';
  static const String doctorSlots = '/doctor/slots';
  static const String doctorAvailability = '/doctor/availability';
  static const String updateDoctorProfile = '/doctor/profile';

  // Appointments
  static const String createAppointment = '/appointments';
  static const String myAppointments = '/appointments/my';
  static const String pendingAppointments = '/appointments/pending';
  static const String allAppointments = '/appointments/all';
  static String appointmentById(String id) => '/appointments/$id';
  static String approveAppointment(String id) => '/appointments/$id/approve';
  static String declineAppointment(String id) => '/appointments/$id/decline';

  // Payments
  static const String initiatePayment = '/payments/initiate';
  static const String confirmPayment = '/payments/confirm';
  static const String paymentWebhook = '/payments/webhook';
  static String paymentReceipt(String appointmentId) =>
      '/payments/$appointmentId/receipt';

  // Prescriptions
  static String createPrescription(String appointmentId) =>
      '/prescriptions/$appointmentId';
  static String getPrescription(String appointmentId) =>
      '/prescriptions/$appointmentId';

  // Calls
  static String callToken(String appointmentId) =>
      '/calls/token/$appointmentId';

  // Home
  static const String patientHome = '/home/patient';
  static const String doctorHome = '/home/doctor';

  // Notifications
  static const String notifications = '/notifications';
  static const String markNotificationsRead = '/notifications/read-all';
}

class ApiEndpoints {
  // Auth
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String googleAuth = '/auth/google';
  static const String googleConfig = '/auth/google-config';
  static const String logout = '/auth/logout';
  static const String refreshToken = '/auth/refresh';
  static const String me = '/auth/me';
  static const String updateProfile = '/auth/me';
  static const String fcmToken = '/auth/fcm-token';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';

  // Upload
  static const String uploadAvatar = '/upload/avatar';

  // Doctor
  static const String doctorProfile = '/doctor/profile';
  static const String doctorSlots = '/doctor/slots';
  static const String doctorAvailability = '/doctor/availability';
  static const String updateDoctorProfile = '/doctor/profile';
  static const String doctorServices = '/doctor/services';
  static String updateService(String id) => '/doctor/services/$id';
  static String deleteService(String id) => '/doctor/services/$id';

  // Patients
  static String patientHistory(String patientId) =>
      '/patients/$patientId/history';

  // Waitlist
  static const String waitlist = '/waitlist';
  static const String waitlistMy = '/waitlist/my';
  static const String waitlistStatus = '/waitlist/status';
  static String waitlistLeave(String date) => '/waitlist/$date';

  // Health profile
  static const String healthProfileMe = '/health-profile/me';
  static String healthProfilePatient(String patientId) =>
      '/health-profile/$patientId';

  // Prescription renewals
  static const String prescriptionRenewals = '/prescription-renewals';
  static const String prescriptionRenewalsMy = '/prescription-renewals/my';
  static const String prescriptionRenewalsPending =
      '/prescription-renewals/pending';
  static String approveRenewal(String id) =>
      '/prescription-renewals/$id/approve';
  static String declineRenewal(String id) =>
      '/prescription-renewals/$id/decline';

  // Appointments
  static const String createAppointment = '/appointments';
  static const String myAppointments = '/appointments/my';
  static const String pendingAppointments = '/appointments/pending';
  static const String allAppointments = '/appointments/all';
  static String appointmentById(String id) => '/appointments/$id';
  static String approveAppointment(String id) => '/appointments/$id/approve';
  static String declineAppointment(String id) => '/appointments/$id/decline';
  static String cancelAppointment(String id) => '/appointments/$id/cancel';
  static String completeAppointment(String id) => '/appointments/$id/complete';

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
  static String prescriptionPdf(String appointmentId) =>
      '/prescriptions/$appointmentId/pdf';

  // Calls
  static String callToken(String appointmentId) =>
      '/calls/token/$appointmentId';
  static String endCall(String appointmentId) => '/calls/end/$appointmentId';

  // Home
  static const String patientHome = '/home/patient';
  static const String doctorHome = '/home/doctor';
  static String doctorEarnings(String period) =>
      '/home/doctor/earnings?period=$period';

  // Notifications
  static const String notifications = '/notifications';
  static const String markNotificationsRead = '/notifications/read-all';
  static String markNotificationRead(String id) => '/notifications/$id/read';

  // Reviews
  static const String reviews = '/reviews';
  static const String reportedReviews = '/reviews/reported';
  static String reportReview(String reviewId) => '/reviews/$reviewId/report';
}

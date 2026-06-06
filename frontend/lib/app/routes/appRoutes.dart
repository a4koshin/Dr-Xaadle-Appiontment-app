class AppRoutes {
  // Auth
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';

  // Auth (continued)
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';

  // Patient
  static const String patientHome = '/patient/home';
  static const String doctorProfile = '/patient/doctor-profile';
  static const String availabilityPicker = '/patient/availability-picker';
  static const String triageForm = '/patient/triage-form';
  static const String payment = '/patient/payment';
  static const String paymentOtp = '/patient/payment-otp';
  static const String receipt = '/patient/receipt';
  static const String appointments = '/patient/appointments';
  static const String notifications = '/patient/notifications';
  static const String prescription = '/patient/prescription';
  static const String patientProfile = '/patient/profile';
  static const String patientCall = '/patient/call';
  static const String review = '/patient/review';
  static const String prescriptionHistory = '/patient/prescription-history';
  static const String paymentHistory = '/patient/payment-history';
  static const String appointmentStatus = '/patient/appointment-status';
  static const String patientHistory = '/patient/history';
  static const String changePassword = '/patient/change-password';
  static const String helpSupport = '/patient/help-support';
  static const String healthProfile = '/patient/health-profile';

  // Doctor
  static const String doctorHome = '/doctor/home';
  static const String doctorPatients = '/doctor/patients';
  static const String doctorPatientDetail = '/doctor/patient-detail';
  static const String doctorCall = '/doctor/call';
  static const String calling = '/shared/calling';
  static const String writePrescription = '/doctor/write-prescription';
  static const String prescriptionReceipt = '/doctor/prescription-receipt';
  static const String doctorSchedule = '/doctor/schedule';
  static const String doctorProfile2 = '/doctor/profile';
  static const String doctorServices = '/doctor/services';
  static const String renewalRequests = '/doctor/renewal-requests';
}

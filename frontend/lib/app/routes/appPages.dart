import 'package:get/get.dart';
import '../../screens/splash/splashPage.dart';
import '../../screens/auth/loginPage.dart';
import '../../screens/auth/registerPage.dart';
import '../../screens/auth/forgotPasswordPage.dart';
import '../../screens/auth/resetPasswordPage.dart';
import '../../screens/patient/patientShellPage.dart';
import '../../screens/doctor/doctorShellPage.dart';
import '../../screens/patient/doctorProfilePage.dart';
import '../../screens/patient/availabilityPickerPage.dart';
import '../../screens/patient/triageFormPage.dart';
import '../../screens/patient/paymentPage.dart';
import '../../screens/patient/paymentOtpPage.dart';
import '../../screens/patient/receiptPage.dart';
import '../../screens/patient/appointmentsPage.dart';
import '../../screens/patient/notificationsPage.dart';
import '../../screens/patient/prescriptionPage.dart';
import '../../screens/patient/profilePage.dart';
import '../../screens/patient/callPage.dart';
import '../../screens/patient/reviewPage.dart';
import '../../screens/patient/prescriptionHistoryPage.dart';
import '../../screens/patient/paymentHistoryPage.dart';
import '../../screens/patient/appointmentStatusPage.dart';
import '../../screens/patient/historyPage.dart';
import '../../screens/patient/changePasswordPage.dart';
import '../../screens/patient/helpSupportPage.dart';
import '../../screens/patient/healthProfilePage.dart';
import '../../screens/doctor/renewalRequestsPage.dart';
import '../../screens/doctor/patientsPage.dart';
import '../../screens/doctor/patientDetailPage.dart';
import '../../screens/shared/callingPage.dart';
import '../../screens/doctor/callPage.dart';
import '../../screens/doctor/writePrescriptionPage.dart';
import '../../screens/doctor/prescriptionReceiptPage.dart';
import '../../screens/doctor/schedulePage.dart';
import '../../screens/doctor/profilePage.dart';
import '../../screens/doctor/servicesManagerPage.dart';
import 'appRoutes.dart';

class AppPages {
  static final pages = [
    GetPage(name: AppRoutes.splash, page: () => const SplashPage()),
    GetPage(name: AppRoutes.login, page: () => const LoginPage()),
    GetPage(name: AppRoutes.register, page: () => const RegisterPage()),
    GetPage(name: AppRoutes.forgotPassword, page: () => const ForgotPasswordPage()),
    GetPage(name: AppRoutes.resetPassword, page: () => const ResetPasswordPage()),

    // Patient
    GetPage(name: AppRoutes.patientHome, page: () => const PatientShellPage()),
    GetPage(
      name: AppRoutes.doctorProfile,
      page: () => const DoctorProfilePage(),
    ),
    GetPage(
      name: AppRoutes.availabilityPicker,
      page: () => const AvailabilityPickerPage(),
    ),
    GetPage(name: AppRoutes.triageForm, page: () => const TriageFormPage()),
    GetPage(name: AppRoutes.payment, page: () => const PaymentPage()),
    GetPage(name: AppRoutes.paymentOtp, page: () => const PaymentOtpPage()),
    GetPage(name: AppRoutes.receipt, page: () => const ReceiptPage()),
    GetPage(name: AppRoutes.appointments, page: () => const AppointmentsPage()),
    GetPage(
      name: AppRoutes.notifications,
      page: () => const NotificationsPage(),
    ),
    GetPage(name: AppRoutes.prescription, page: () => const PrescriptionPage()),
    GetPage(
      name: AppRoutes.patientProfile,
      page: () => const PatientProfilePage(),
    ),
    GetPage(name: AppRoutes.patientCall, page: () => const PatientCallPage()),
    GetPage(name: AppRoutes.review, page: () => const ReviewPage()),
    GetPage(
      name: AppRoutes.prescriptionHistory,
      page: () => const PrescriptionHistoryPage(),
    ),
    GetPage(
      name: AppRoutes.paymentHistory,
      page: () => const PaymentHistoryPage(),
    ),
    GetPage(
      name: AppRoutes.appointmentStatus,
      page: () => const AppointmentStatusPage(),
    ),
    GetPage(
      name: AppRoutes.patientHistory,
      page: () => const PatientHistoryPage(),
    ),
    GetPage(
      name: AppRoutes.changePassword,
      page: () => const ChangePasswordPage(),
    ),
    GetPage(
      name: AppRoutes.helpSupport,
      page: () => const HelpSupportPage(),
    ),
    GetPage(
      name: AppRoutes.healthProfile,
      page: () => const HealthProfilePage(),
    ),

    // Doctor
    GetPage(name: AppRoutes.doctorHome, page: () => const DoctorShellPage()),
    GetPage(
      name: AppRoutes.doctorPatients,
      page: () => const DoctorPatientsPage(),
    ),
    GetPage(
      name: AppRoutes.doctorPatientDetail,
      page: () => const PatientDetailPage(),
    ),
    GetPage(name: AppRoutes.calling, page: () => const CallingPage()),
    GetPage(name: AppRoutes.doctorCall, page: () => const DoctorCallPage()),
    GetPage(
      name: AppRoutes.writePrescription,
      page: () => const WritePrescriptionPage(),
    ),
    GetPage(
      name: AppRoutes.prescriptionReceipt,
      page: () => const PrescriptionReceiptPage(),
    ),
    GetPage(name: AppRoutes.doctorSchedule, page: () => const SchedulePage()),
    GetPage(
      name: AppRoutes.doctorProfile2,
      page: () => const DoctorProfileEditPage(),
    ),
    GetPage(
      name: AppRoutes.doctorServices,
      page: () => const ServicesManagerPage(),
    ),
    GetPage(
      name: AppRoutes.renewalRequests,
      page: () => const RenewalRequestsPage(),
    ),
  ];
}

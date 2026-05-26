import 'package:get/get.dart';
import '../../screens/splash/splashPage.dart';
import '../../screens/auth/loginPage.dart';
import '../../screens/auth/registerPage.dart';
import '../../screens/patient/homePage.dart';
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
import '../../screens/doctor/homePage.dart';
import '../../screens/doctor/patientsPage.dart';
import '../../screens/doctor/patientDetailPage.dart';
import '../../screens/doctor/callPage.dart';
import '../../screens/doctor/writePrescriptionPage.dart';
import '../../screens/doctor/schedulePage.dart';
import '../../screens/doctor/profilePage.dart';
import '../../screens/doctor/servicesManagerPage.dart';
import 'appRoutes.dart';

class AppPages {
  static final pages = [
    GetPage(name: AppRoutes.splash, page: () => const SplashPage()),
    GetPage(name: AppRoutes.login, page: () => const LoginPage()),
    GetPage(name: AppRoutes.register, page: () => const RegisterPage()),

    // Patient
    GetPage(name: AppRoutes.patientHome, page: () => const PatientHomePage()),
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

    // Doctor
    GetPage(name: AppRoutes.doctorHome, page: () => const DoctorHomePage()),
    GetPage(
      name: AppRoutes.doctorPatients,
      page: () => const DoctorPatientsPage(),
    ),
    GetPage(
      name: AppRoutes.doctorPatientDetail,
      page: () => const PatientDetailPage(),
    ),
    GetPage(name: AppRoutes.doctorCall, page: () => const DoctorCallPage()),
    GetPage(
      name: AppRoutes.writePrescription,
      page: () => const WritePrescriptionPage(),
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
  ];
}

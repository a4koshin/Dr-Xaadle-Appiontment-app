import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/models/enums/user_role.dart';
import '../app/screens/auth/complete_registration_screen.dart';
import '../app/screens/auth/forgot_password_screen.dart';
import '../app/screens/auth/login_screen.dart';
import '../app/screens/auth/phone_otp_verification_screen.dart';
import '../app/screens/auth/register_screen.dart';
import '../app/screens/auth/reset_password_screen.dart';
import '../app/screens/auth/splash_screen.dart';
import '../app/screens/doctor/doctor_edit_profile_screen.dart';
import '../app/screens/doctor/doctor_earnings_screen.dart';
import '../app/screens/doctor/doctor_reports_screen.dart';
import '../app/screens/doctor/doctor_reported_reviews_screen.dart';
import '../app/screens/doctor/doctor_shell.dart';
import '../app/screens/doctor/patient_detail_screen.dart';
import '../app/screens/doctor/prescription_receipt_screen.dart';
import '../app/screens/doctor/renewal_requests_screen.dart';
import '../app/screens/doctor/schedule_manager_screen.dart';
import '../app/screens/doctor/write_prescription_screen.dart';
import '../app/screens/patient/appointment_status_screen.dart';
import '../app/screens/patient/appointments_list_screen.dart';
import '../app/screens/patient/choose_visit_type_screen.dart';
import '../app/screens/patient/availability_picker_screen.dart';
import '../app/screens/patient/doctor_profile_screen.dart';
import '../app/screens/patient/chat_conversation_screen.dart';
import '../app/screens/patient/notification_preferences_screen.dart';
import '../app/screens/patient/notifications_screen.dart';
import '../app/screens/patient/patient_shell.dart';
import '../app/screens/patient/payment_history_screen.dart';
import '../app/screens/patient/payment_methods_screen.dart';
import '../app/screens/patient/payment_invoice_screen.dart';
import '../app/screens/patient/payment_receipt_screen.dart';
import '../app/screens/patient/payment_screen.dart';
import '../app/screens/patient/medical_profile_screen.dart';
import '../app/screens/patient/personal_information_screen.dart';
import '../app/screens/patient/privacy_security_screen.dart';
import '../app/screens/patient/prescription_detail_screen.dart';
import '../app/screens/patient/prescriptions_list_screen.dart';
import '../app/screens/patient/request_renewal_screen.dart';
import '../app/screens/patient/reschedule_appointment_screen.dart';
import '../app/screens/patient/reviews_list_screen.dart';
import '../app/screens/patient/triage_form_screen.dart';
import '../app/screens/patient/join_waitlist_screen.dart';
import '../app/screens/patient/language_settings_screen.dart';
import '../app/screens/patient/write_review_screen.dart';
import '../app/screens/shared/audio_call_screen.dart';
import '../app/screens/shared/call_screen.dart';
import '../app/screens/shared/video_call_screen.dart';
import '../app/state/auth_provider.dart';

/// Route paths aligned with backend API modules (`/api/*`).
abstract final class AppRoutes {
  static const splash = '/';
  static const authLogin = '/auth/login';
  static const authRegister = '/auth/register';
  static const authPhoneOtp = '/auth/phone-otp';
  static const authCompleteRegistration = '/auth/complete-registration';
  static const authForgotPassword = '/auth/forgot-password';
  static const authResetPassword = '/auth/reset-password';

  static const homePatient = '/home/patient';
  static const homeDoctor = '/home/doctor';

  static const doctorProfile = '/doctor/profile';
  static const doctorSlots = '/doctor/slots';
  static const chooseVisitType = '/appointments/choose-visit-type';
  static const doctorAvailability = '/doctor/availability';
  static const doctorRenewals = '/doctor/renewals';
  static const doctorEarnings = '/doctor/earnings';
  static const doctorReports = '/doctor/reports';
  static const doctorReportedReviews = '/doctor/reported-reviews';

  static const appointmentsMy = '/appointments/my';
  static const appointmentsAll = '/appointments/all';
  static const appointmentsBook = '/appointments/book';

  static const prescriptions = '/prescriptions';
  static const paymentsInitiate = '/payments/initiate';

  static const notifications = '/notifications';
  static const notificationPreferences = '/notifications/preferences';
  static const personalInformation = '/profile/personal-information';
  static const doctorEditProfile = '/profile/doctor-edit-profile';
  static const medicalProfile = '/profile/medical-profile';
  static const paymentMethods = '/profile/payment-methods';
  static const paymentHistory = '/profile/payment-history';
  static const privacySecurity = '/profile/privacy-security';
  static const languageSettings = '/profile/language';
  static const reviews = '/reviews';
  static const reviewsList = '/reviews/list';
  static const waitlistJoin = '/waitlist/join';

  static String chatConversation(String appointmentId) =>
      '/chat/$appointmentId';

  static String appointment(String id) => '/appointments/$id';
  static String appointmentReschedule(String id) =>
      '/appointments/$id/reschedule';
  static String paymentReceipt(String appointmentId) =>
      '/payments/$appointmentId/receipt';
  static String paymentInvoice(String appointmentId) =>
      '/payments/$appointmentId/invoice';
  static String prescription(String appointmentId) =>
      '/prescriptions/$appointmentId';
  static String prescriptionWrite(String appointmentId) =>
      '/prescriptions/$appointmentId/write';
  static String prescriptionRenew(String prescriptionId) =>
      '/prescriptions/$prescriptionId/renew';
  static String call(String appointmentId) => '/calls/$appointmentId';
  static const audioCall = '/audio-call';
  static const videoCall = '/video-call';
}

/// Single entry point for all app navigation and route registration.
abstract final class AppRouter {
  static final navigatorKey = GlobalKey<NavigatorState>();
  static DateTime? _lastCallRoutePushAt;

  static Map<String, WidgetBuilder> get routes => {
    AppRoutes.splash: (_) => const SplashScreen(),
    AppRoutes.authLogin: (_) => const LoginScreen(),
    AppRoutes.authRegister: (_) => const RegisterScreen(),
    AppRoutes.authForgotPassword: (_) => const ForgotPasswordScreen(),
    AppRoutes.homePatient: (_) => const PatientShell(),
    AppRoutes.homeDoctor: (_) => const DoctorShell(),
    AppRoutes.doctorProfile: (_) => const DoctorProfileScreen(),
    AppRoutes.chooseVisitType: (_) => const ChooseVisitTypeScreen(),
    AppRoutes.doctorSlots: (_) => const AvailabilityPickerScreen(),
    AppRoutes.doctorAvailability: (_) => const ScheduleManagerScreen(),
    AppRoutes.doctorRenewals: (_) => const RenewalRequestsScreen(),
    AppRoutes.doctorEarnings: (_) => const DoctorEarningsScreen(),
    AppRoutes.doctorReports: (_) => const DoctorReportsScreen(),
    AppRoutes.doctorReportedReviews: (_) => const DoctorReportedReviewsScreen(),
    AppRoutes.appointmentsMy: (_) => const AppointmentsListScreen(),
    AppRoutes.appointmentsBook: (_) => const TriageFormScreen(),
    AppRoutes.prescriptions: (_) => const PrescriptionsListScreen(),
    AppRoutes.notifications: (_) => const NotificationsScreen(),
    AppRoutes.notificationPreferences: (_) =>
        const NotificationPreferencesScreen(),
    AppRoutes.personalInformation: (_) => const PersonalInformationScreen(),
    AppRoutes.doctorEditProfile: (_) => const DoctorEditProfileScreen(),
    AppRoutes.medicalProfile: (_) => const MedicalProfileScreen(),
    AppRoutes.paymentMethods: (_) => const PaymentMethodsScreen(),
    AppRoutes.paymentHistory: (_) => const PaymentHistoryScreen(),
    AppRoutes.privacySecurity: (_) => const PrivacySecurityScreen(),
    AppRoutes.reviewsList: (_) => const ReviewsListScreen(),
    AppRoutes.languageSettings: (_) => const LanguageSettingsScreen(),
  };

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final name = settings.name;
    if (name == null) {
      return null;
    }

    if (name == AppRoutes.authResetPassword) {
      final email = _readStringArgument(settings.arguments);
      return _page(ResetPasswordScreen(email: email));
    }

    if (name == AppRoutes.authPhoneOtp) {
      final args = settings.arguments;
      if (args is PhoneOtpRouteArgs) {
        return _page(
          PhoneOtpVerificationScreen(phone: args.phone, purpose: args.purpose),
        );
      }
    }

    if (name == AppRoutes.authCompleteRegistration) {
      final args = settings.arguments;
      if (args is CompleteRegistrationRouteArgs) {
        return _page(
          CompleteRegistrationScreen(
            phone: args.phone,
            phoneVerificationToken: args.phoneVerificationToken,
          ),
        );
      }
    }

    if (name == AppRoutes.paymentsInitiate) {
      final appointmentId = _readStringArgument(settings.arguments);
      return _page(PaymentScreen(appointmentId: appointmentId));
    }

    if (name == AppRoutes.reviews) {
      final appointmentId = _readStringArgument(settings.arguments);
      return _page(WriteReviewScreen(appointmentId: appointmentId));
    }

    if (name == AppRoutes.waitlistJoin) {
      final date = _readStringArgument(settings.arguments);
      return _page(JoinWaitlistScreen(date: date));
    }

    if (name.startsWith('/appointments/') && name.endsWith('/reschedule')) {
      final id = name
          .substring('/appointments/'.length)
          .replaceAll('/reschedule', '');
      return _page(RescheduleAppointmentScreen(appointmentId: id));
    }

    if (name.startsWith('/appointments/')) {
      final id = name.substring('/appointments/'.length);
      if (_isReservedAppointmentSegment(id)) {
        return null;
      }
      return _page(_AppointmentRouteScreen(appointmentId: id));
    }

    if (name.startsWith('/payments/') && name.endsWith('/receipt')) {
      final parts = name.split('/');
      if (parts.length == 4) {
        return _page(PaymentReceiptScreen(appointmentId: parts[2]));
      }
    }

    if (name.startsWith('/payments/') && name.endsWith('/invoice')) {
      final parts = name.split('/');
      if (parts.length == 4) {
        return _page(PaymentInvoiceScreen(appointmentId: parts[2]));
      }
    }

    if (name.startsWith('/prescriptions/')) {
      final remainder = name.substring('/prescriptions/'.length);
      if (remainder.endsWith('/write')) {
        final appointmentId = remainder.replaceAll('/write', '');
        return _page(WritePrescriptionScreen(appointmentId: appointmentId));
      }
      if (remainder.endsWith('/renew')) {
        final prescriptionId = remainder.replaceAll('/renew', '');
        return _page(RequestRenewalScreen(prescriptionId: prescriptionId));
      }
      if (remainder.isNotEmpty) {
        return _page(_PrescriptionRouteScreen(appointmentId: remainder));
      }
    }

    if (name == AppRoutes.audioCall) {
      final args = settings.arguments;
      String? peerName;
      String? peerAvatarUrl;
      if (args is Map) {
        peerName = args['peerName'] as String?;
        peerAvatarUrl = args['peerAvatarUrl'] as String?;
      }
      return _page(
        AudioCallScreen(peerName: peerName, peerAvatarUrl: peerAvatarUrl),
      );
    }

    if (name == AppRoutes.videoCall) {
      final args = settings.arguments;
      String? peerName;
      String? peerAvatarUrl;
      if (args is Map) {
        peerName = args['peerName'] as String?;
        peerAvatarUrl = args['peerAvatarUrl'] as String?;
      }
      return _page(
        VideoCallScreen(peerName: peerName, peerAvatarUrl: peerAvatarUrl),
      );
    }

    if (name.startsWith('/calls/')) {
      final appointmentId = name.substring('/calls/'.length);
      return _page(CallScreen(appointmentId: appointmentId));
    }

    if (name.startsWith('/chat/')) {
      final appointmentId = name.substring('/chat/'.length);
      if (appointmentId.isNotEmpty) {
        return _page(ChatConversationScreen(appointmentId: appointmentId));
      }
    }

    return null;
  }

  static bool _isReservedAppointmentSegment(String segment) {
    return segment == 'my' ||
        segment == 'all' ||
        segment == 'pending' ||
        segment == 'book';
  }

  static MaterialPageRoute<dynamic> _page(Widget child) {
    return MaterialPageRoute<dynamic>(builder: (_) => child);
  }

  static String _readStringArgument(Object? argument) {
    if (argument is String) {
      return argument;
    }
    return '';
  }

  // --- Navigation helpers (use these instead of Navigator.pushNamed directly) ---

  static void goLogin(BuildContext context, {bool replace = true}) {
    final navigator = Navigator.of(context, rootNavigator: true);
    if (replace) {
      navigator.pushNamedAndRemoveUntil(AppRoutes.authLogin, (route) => false);
      return;
    }
    navigator.pushNamed(AppRoutes.authLogin);
  }

  static void goRegister(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.authRegister);
  }

  static void goPhoneOtpVerification(
    BuildContext context, {
    required String phone,
    required String purpose,
  }) {
    Navigator.of(context).pushNamed(
      AppRoutes.authPhoneOtp,
      arguments: PhoneOtpRouteArgs(phone: phone, purpose: purpose),
    );
  }

  static void goCompleteRegistration(
    BuildContext context, {
    required String phone,
    required String phoneVerificationToken,
  }) {
    Navigator.of(context).pushNamed(
      AppRoutes.authCompleteRegistration,
      arguments: CompleteRegistrationRouteArgs(
        phone: phone,
        phoneVerificationToken: phoneVerificationToken,
      ),
    );
  }

  static void goForgotPassword(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.authForgotPassword);
  }

  static void goResetPassword(BuildContext context, {required String email}) {
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.authResetPassword, arguments: email);
  }

  static void goResetPasswordAndClearStack(
    BuildContext context, {
    required String email,
  }) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.authResetPassword,
      (route) => false,
      arguments: email,
    );
  }

  static void goPatientHome(BuildContext context) {
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.homePatient, (route) => false);
  }

  static void goDoctorHome(BuildContext context) {
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.homeDoctor, (route) => false);
  }

  static void goHomeForRole(BuildContext context, UserRole role) {
    if (role == UserRole.doctor) {
      goDoctorHome(context);
      return;
    }
    goPatientHome(context);
  }

  static void goDoctorProfile(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.doctorProfile);
  }

  static void goChooseVisitType(BuildContext context) {
    // Visit-type step removed from booking; go straight to slots.
    Navigator.of(context).pushNamed(AppRoutes.doctorSlots);
  }

  /// After creating a PENDING_PAYMENT reservation, open payment and keep home under it.
  static void goPaymentAndClearToHome(
    BuildContext context,
    String appointmentId,
  ) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.paymentsInitiate,
      (route) =>
          route.settings.name == AppRoutes.homePatient ||
          route.settings.name == AppRoutes.homeDoctor,
      arguments: appointmentId,
    );
  }

  static void goDoctorSlots(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.doctorSlots);
  }

  static void goDoctorAvailability(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.doctorAvailability);
  }

  static void goDoctorRenewals(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.doctorRenewals);
  }

  static void goDoctorEarnings(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.doctorEarnings);
  }

  static void goDoctorReports(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.doctorReports);
  }

  static void goDoctorReportedReviews(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.doctorReportedReviews);
  }

  static void goAppointmentsMy(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.appointmentsMy);
  }

  static void goAppointmentBook(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.appointmentsBook);
  }

  static void goAppointment(BuildContext context, String appointmentId) {
    Navigator.of(context).pushNamed(AppRoutes.appointment(appointmentId));
  }

  static void goAppointmentAndClearToHome(
    BuildContext context,
    String appointmentId,
    UserRole role,
  ) {
    final homeRoute = role == UserRole.doctor
        ? AppRoutes.homeDoctor
        : AppRoutes.homePatient;

    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.appointment(appointmentId),
      (route) => route.settings.name == homeRoute,
    );
  }

  static void goAppointmentReschedule(
    BuildContext context,
    String appointmentId,
  ) {
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.appointmentReschedule(appointmentId));
  }

  static void goPrescriptions(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.prescriptions);
  }

  static void goPaymentInitiate(BuildContext context, String appointmentId) {
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.paymentsInitiate, arguments: appointmentId);
  }

  static void goPaymentReceipt(BuildContext context, String appointmentId) {
    Navigator.of(
      context,
    ).pushReplacementNamed(AppRoutes.paymentReceipt(appointmentId));
  }

  static void goPaymentInvoice(BuildContext context, String appointmentId) {
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.paymentInvoice(appointmentId));
  }

  static void goPrescription(BuildContext context, String appointmentId) {
    Navigator.of(context).pushNamed(AppRoutes.prescription(appointmentId));
  }

  static void goPrescriptionWrite(BuildContext context, String appointmentId) {
    Navigator.of(context).pushNamed(AppRoutes.prescriptionWrite(appointmentId));
  }

  static void goRequestRenewal(BuildContext context, String prescriptionId) {
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.prescriptionRenew(prescriptionId));
  }

  static void goPrescriptionWriteReceipt(
    BuildContext context,
    String appointmentId,
  ) {
    Navigator.of(
      context,
    ).pushReplacementNamed(AppRoutes.prescription(appointmentId));
  }

  static void goCall(BuildContext context, String appointmentId) {
    Navigator.of(context).pushNamed(AppRoutes.call(appointmentId));
  }

  static void goAudioCall(
    BuildContext? context, {
    String? peerName,
    String? peerAvatarUrl,
  }) {
    _pushCallRoute(
      AppRoutes.audioCall,
      peerName: peerName,
      peerAvatarUrl: peerAvatarUrl,
    );
  }

  static void goVideoCall(
    BuildContext? context, {
    String? peerName,
    String? peerAvatarUrl,
  }) {
    _pushCallRoute(
      AppRoutes.videoCall,
      peerName: peerName,
      peerAvatarUrl: peerAvatarUrl,
    );
  }

  static void _pushCallRoute(
    String route, {
    String? peerName,
    String? peerAvatarUrl,
  }) {
    final navigator = navigatorKey.currentState;
    if (navigator == null) {
      debugPrint('[WEBRTC] $route navigation failed (no navigator)');
      return;
    }
    final now = DateTime.now();
    if (_lastCallRoutePushAt != null &&
        now.difference(_lastCallRoutePushAt!) <
            const Duration(milliseconds: 800)) {
      return;
    }
    String? topName;
    navigator.popUntil((current) {
      topName ??= current.settings.name;
      return true;
    });
    if (topName == AppRoutes.audioCall || topName == AppRoutes.videoCall) {
      return;
    }
    navigator.pushNamed(
      route,
      arguments: {'peerName': peerName, 'peerAvatarUrl': peerAvatarUrl},
    );
    _lastCallRoutePushAt = now;
  }

  static void goNotifications(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.notifications);
  }

  static void goNotificationPreferences(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.notificationPreferences);
  }

  static void goPersonalInformation(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.personalInformation);
  }

  static void goDoctorEditProfile(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.doctorEditProfile);
  }

  static void goMedicalProfile(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.medicalProfile);
  }

  static void goPaymentMethods(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.paymentMethods);
  }

  static void goPaymentHistory(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.paymentHistory);
  }

  static void goPrivacySecurity(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.privacySecurity);
  }

  static void goLanguageSettings(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.languageSettings);
  }

  static void goChatConversation(BuildContext context, String appointmentId) {
    Navigator.of(context).pushNamed(AppRoutes.chatConversation(appointmentId));
  }

  static void goPatientChatTab(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const PatientShell(initialIndex: 2),
      ),
    );
  }

  static void goPatientVisitsTab(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const PatientShell(initialIndex: 1),
      ),
      (route) => false,
    );
  }

  static void goReview(BuildContext context, String appointmentId) {
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.reviews, arguments: appointmentId);
  }

  static void goReviewsList(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.reviewsList);
  }

  static void goJoinWaitlist(BuildContext context, String date) {
    Navigator.of(context).pushNamed(AppRoutes.waitlistJoin, arguments: date);
  }

  static void pop(BuildContext context) {
    Navigator.of(context).pop();
  }
}

class PhoneOtpRouteArgs {
  const PhoneOtpRouteArgs({required this.phone, required this.purpose});

  final String phone;
  final String purpose;
}

class CompleteRegistrationRouteArgs {
  const CompleteRegistrationRouteArgs({
    required this.phone,
    required this.phoneVerificationToken,
  });

  final String phone;
  final String phoneVerificationToken;
}

/// Picks patient vs doctor appointment detail screen by role.
class _AppointmentRouteScreen extends StatelessWidget {
  const _AppointmentRouteScreen({required this.appointmentId});

  final String appointmentId;

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().userRole;
    if (role == UserRole.doctor) {
      return PatientDetailScreen(appointmentId: appointmentId);
    }
    return AppointmentStatusScreen(appointmentId: appointmentId);
  }
}

/// Picks patient prescription detail vs doctor receipt by role.
class _PrescriptionRouteScreen extends StatelessWidget {
  const _PrescriptionRouteScreen({required this.appointmentId});

  final String appointmentId;

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().userRole;
    if (role == UserRole.doctor) {
      return PrescriptionReceiptScreen(appointmentId: appointmentId);
    }
    return PrescriptionDetailScreen(appointmentId: appointmentId);
  }
}

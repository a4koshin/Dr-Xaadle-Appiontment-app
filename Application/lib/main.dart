import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'app/services/api_client.dart';
import 'app/services/appointment_service.dart';
import 'app/services/auth_service.dart';
import 'app/services/call_service.dart';
import 'app/services/chat_service.dart';
import 'app/services/doctor_service.dart';
import 'app/services/google_sign_in_service.dart';
import 'app/services/health_profile_service.dart';
import 'app/services/home_service.dart';
import 'app/services/locale_storage_service.dart';
import 'app/services/notification_preferences_service.dart';
import 'app/services/notification_service.dart';
import 'app/services/payment_preferences_service.dart';
import 'app/services/payment_service.dart';
import 'app/services/prescription_service.dart';
import 'app/services/push_notification_service.dart';
import 'app/services/renewal_service.dart';
import 'app/services/review_service.dart';
import 'app/services/socket_service.dart';
import 'app/services/token_storage_service.dart';
import 'app/services/upload_service.dart';
import 'app/services/waitlist_service.dart';
import 'app/services/webrtc_call_controller.dart';
import 'app/state/appointment_provider.dart';
import 'app/state/audio_call_provider.dart';
import 'app/state/auth_provider.dart';
import 'app/state/call_provider.dart';
import 'app/state/chat_provider.dart';
import 'app/state/doctor_earnings_provider.dart';
import 'app/state/doctor_home_provider.dart';
import 'app/state/doctor_provider.dart';
import 'app/state/doctor_reports_provider.dart';
import 'app/state/notification_preferences_provider.dart';
import 'app/state/notification_provider.dart';
import 'app/state/payment_preferences_provider.dart';
import 'app/state/payment_provider.dart';
import 'app/state/prescription_provider.dart';
import 'app/state/health_profile_provider.dart';
import 'app/state/locale_provider.dart';
import 'app/state/patient_home_provider.dart';
import 'app/state/renewal_provider.dart';
import 'app/state/review_provider.dart';
import 'app/state/splash_provider.dart';
import 'app/state/waitlist_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PushNotificationService.setupFirebaseBackgroundHandler();

  final tokenStorage = TokenStorageService();
  final apiClient = ApiClient(tokenStorage: tokenStorage);

  final authService = AuthService(
    apiClient: apiClient,
    tokenStorage: tokenStorage,
  );
  final doctorService = DoctorService(apiClient: apiClient);
  final homeService = HomeService(apiClient: apiClient);
  final healthProfileService = HealthProfileService(apiClient: apiClient);
  final appointmentService = AppointmentService(apiClient: apiClient);
  final paymentService = PaymentService(apiClient: apiClient);
  final paymentPreferencesService = PaymentPreferencesService();
  final prescriptionService = PrescriptionService(apiClient: apiClient);
  final renewalService = RenewalService(apiClient: apiClient);
  final notificationService = NotificationService(apiClient: apiClient);
  final notificationPreferencesService = NotificationPreferencesService(
    apiClient: apiClient,
  );
  final callService = CallService(apiClient: apiClient);
  final chatService = ChatService(apiClient: apiClient);
  final socketService = SocketService();
  final pushNotificationService = PushNotificationService(
    authService: authService,
  );
  final googleSignInService = GoogleSignInService();
  final waitlistService = WaitlistService(apiClient: apiClient);
  final localeStorageService = LocaleStorageService();

  await pushNotificationService.initialize();

  runApp(
    MultiProvider(
      providers: [
        Provider<TokenStorageService>.value(value: tokenStorage),
        Provider<ApiClient>.value(value: apiClient),
        Provider<AuthService>.value(value: authService),
        Provider<DoctorService>.value(value: doctorService),
        Provider<HomeService>.value(value: homeService),
        Provider<HealthProfileService>.value(value: healthProfileService),
        Provider<AppointmentService>.value(value: appointmentService),
        Provider<PaymentService>.value(value: paymentService),
        Provider<PaymentPreferencesService>.value(
          value: paymentPreferencesService,
        ),
        Provider<PrescriptionService>.value(value: prescriptionService),
        Provider<RenewalService>.value(value: renewalService),
        Provider<NotificationService>.value(value: notificationService),
        Provider<NotificationPreferencesService>.value(
          value: notificationPreferencesService,
        ),
        Provider<ReviewService>(
          create: (_) => ReviewService(apiClient: apiClient),
        ),
        Provider<UploadService>(
          create: (_) => UploadService(apiClient: apiClient),
        ),
        Provider<CallService>.value(value: callService),
        Provider<ChatService>.value(value: chatService),
        Provider<SocketService>.value(value: socketService),
        Provider<PushNotificationService>.value(value: pushNotificationService),
        Provider<GoogleSignInService>.value(value: googleSignInService),
        Provider<WaitlistService>.value(value: waitlistService),
        Provider<LocaleStorageService>.value(value: localeStorageService),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(
            authService: authService,
            googleSignInService: googleSignInService,
          ),
        ),
        ChangeNotifierProvider<SplashProvider>(
          create: (_) => SplashProvider(authService: authService),
        ),
        ChangeNotifierProvider<DoctorProvider>(
          create: (_) => DoctorProvider(doctorService: doctorService),
        ),
        ChangeNotifierProvider<DoctorHomeProvider>(
          create: (_) => DoctorHomeProvider(homeService: homeService),
        ),
        ChangeNotifierProvider<DoctorEarningsProvider>(
          create: (_) => DoctorEarningsProvider(homeService: homeService),
        ),
        ChangeNotifierProvider<DoctorReportsProvider>(
          create: (_) => DoctorReportsProvider(doctorService: doctorService),
        ),
        ChangeNotifierProvider<PatientHomeProvider>(
          create: (_) => PatientHomeProvider(homeService: homeService),
        ),
        ChangeNotifierProvider<HealthProfileProvider>(
          create: (_) =>
              HealthProfileProvider(healthProfileService: healthProfileService),
        ),
        ChangeNotifierProvider<AppointmentProvider>(
          create: (_) =>
              AppointmentProvider(appointmentService: appointmentService),
        ),
        ChangeNotifierProvider<PaymentProvider>(
          create: (_) => PaymentProvider(paymentService: paymentService),
        ),
        ChangeNotifierProvider<PaymentPreferencesProvider>(
          create: (_) => PaymentPreferencesProvider(
            paymentPreferencesService: paymentPreferencesService,
          ),
        ),
        ChangeNotifierProvider<PrescriptionProvider>(
          create: (_) =>
              PrescriptionProvider(prescriptionService: prescriptionService),
        ),
        ChangeNotifierProvider<RenewalProvider>(
          create: (_) => RenewalProvider(renewalService: renewalService),
        ),
        ChangeNotifierProvider<NotificationProvider>(
          create: (_) => NotificationProvider(
            notificationService: notificationService,
            socketService: socketService,
          ),
        ),
        ChangeNotifierProvider<NotificationPreferencesProvider>(
          create: (_) => NotificationPreferencesProvider(
            notificationPreferencesService: notificationPreferencesService,
          ),
        ),
        ChangeNotifierProvider<CallProvider>(
          create: (_) => CallProvider(
            callService: callService,
            socketService: socketService,
          ),
        ),
        ChangeNotifierProvider<AudioCallProvider>(
          create: (_) => AudioCallProvider(
            callService: callService,
            socketService: socketService,
            tokenStorage: tokenStorage,
          ),
        ),
        ChangeNotifierProvider<WebrtcCallController>(
          create: (_) => WebrtcCallController(),
        ),
        ChangeNotifierProvider<ChatProvider>(
          create: (_) => ChatProvider(
            chatService: chatService,
            socketService: socketService,
            pushNotificationService: pushNotificationService,
            tokenStorage: tokenStorage,
          ),
        ),
        ChangeNotifierProvider<ReviewProvider>(
          create: (context) =>
              ReviewProvider(reviewService: context.read<ReviewService>()),
        ),
        ChangeNotifierProvider<WaitlistProvider>(
          create: (_) => WaitlistProvider(waitlistService: waitlistService),
        ),
        ChangeNotifierProvider<LocaleProvider>(
          create: (_) =>
              LocaleProvider(localeStorageService: localeStorageService)
                ..loadSavedLocale(),
        ),
      ],
      child: const DrXaadleApp(),
    ),
  );
}

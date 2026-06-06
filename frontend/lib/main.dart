import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'app/routes/appPages.dart';
import 'app/routes/appRoutes.dart';
import 'app/theme/appTheme.dart';
import 'controllers/authController.dart';
import 'controllers/appointmentController.dart';
import 'controllers/doctorController.dart';
import 'controllers/paymentController.dart';
import 'controllers/prescriptionController.dart';
import 'controllers/callController.dart';
import 'controllers/callInviteController.dart';
import 'controllers/homeController.dart';
import 'controllers/notificationController.dart';
import 'controllers/doctorHomeController.dart';
import 'controllers/reviewController.dart';
import 'controllers/chatController.dart';
import 'controllers/navigationController.dart';
import 'controllers/healthProfileController.dart';
import 'controllers/renewalController.dart';
import 'core/network/apiClient.dart';
import 'core/services/pushNotificationService.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  ApiClient.init();
  await PushNotificationService.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Dr. Xaadle',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.splash,
      getPages: AppPages.pages,
      initialBinding: BindingsBuilder(() {
        Get.put(CallInviteController(), permanent: true);
        Get.put(AuthController(), permanent: true);
        Get.put(AppointmentController());
        Get.put(DoctorController());
        Get.put(PaymentController());
        Get.put(PrescriptionController());
        Get.put(CallController());
        Get.put(HomeController());
        Get.put(NotificationController());
        Get.put(DoctorHomeController());
        Get.put(ReviewController());
        Get.put(ChatController(), permanent: true);
        Get.put(NavigationController());
        Get.put(HealthProfileController());
        Get.put(RenewalController());
      }),
    );
  }
}

import 'package:get/get.dart';

class NavigationController extends GetxController {
  final doctorTabIndex = 0.obs;
  final patientTabIndex = 0.obs;

  void resetToHome() {
    doctorTabIndex.value = 0;
    patientTabIndex.value = 0;
  }
}

import 'package:get/get.dart';
import '../data/repositories/homeRepository.dart';
import '../data/models/appointmentModel.dart';
import '../data/models/prescriptionModel.dart';

class HomeController extends GetxController {
  final HomeRepository _repository = HomeRepository();

  final isLoading = false.obs;
  final errorMessage = ''.obs;

  // Patient home
  final upcomingAppointment = Rxn<AppointmentModel>();
  final lastPrescription = Rxn<PrescriptionModel>();
  final unreadNotificationCount = 0.obs;
  final countdownMs = Rxn<int>();

  // Doctor home stats
  final pendingCount = 0.obs;
  final confirmedToday = 0.obs;
  final completedToday = 0.obs;
  final dailyEarnings = 0.0.obs;
  final todayAppointments = <AppointmentModel>[].obs;

  @override
  void onInit() {
    super.onInit();
  }

  Future<void> fetchPatientHome() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.getPatientHome();
      final data = res['data'];

      upcomingAppointment.value = data['upcomingAppointment'] != null
          ? AppointmentModel.fromJson(data['upcomingAppointment'])
          : null;

      lastPrescription.value = data['lastPrescription'] != null
          ? PrescriptionModel.fromJson(data['lastPrescription'])
          : null;

      unreadNotificationCount.value = data['unreadNotificationCount'] ?? 0;

      countdownMs.value = data['countdownMs'];
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchDoctorHome() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.getDoctorHome();
      final data = res['data'];
      final stats = data['stats'];

      pendingCount.value = stats['pendingCount'] ?? 0;
      confirmedToday.value = stats['confirmedToday'] ?? 0;
      completedToday.value = stats['completedToday'] ?? 0;
      dailyEarnings.value = (stats['dailyEarnings'] ?? 0.0).toDouble();

      final list = data['todayAppointments'] as List<dynamic>;
      todayAppointments.value = list
          .map((e) => AppointmentModel.fromJson(e))
          .toList();
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  String getCountdownText() {
    if (countdownMs.value == null) return '';

    final duration = Duration(milliseconds: countdownMs.value!);

    if (duration.isNegative) return 'Starting now';

    final days = duration.inDays;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;

    if (days > 0) return '$days days $hours hrs';
    if (hours > 0) return '$hours hrs $minutes min';
    return '$minutes min';
  }

  String _parseError(dynamic e) {
    try {
      return e.response?.data['message'] ?? 'Something went wrong.';
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }
}

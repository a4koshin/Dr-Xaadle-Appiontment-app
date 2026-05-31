import 'package:get/get.dart';
import 'package:dio/dio.dart';
import '../data/repositories/appointmentRepository.dart';
import '../data/models/appointmentModel.dart';
import '../app/routes/appRoutes.dart';

class AppointmentController extends GetxController {
  final AppointmentRepository _repository = AppointmentRepository();

  final isLoading = false.obs;
  final isDetailLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;

  bool _myApptsLoaded = false;

  final appointments = <AppointmentModel>[].obs;
  final pendingAppointments = <AppointmentModel>[].obs;
  final selectedAppointment = Rxn<AppointmentModel>();

  // Triage form fields
  final symptoms = ''.obs;
  final severity = 5.obs;
  final duration = ''.obs;
  final notes = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchMyAppointments();
  }

  Future<void> fetchMyAppointments() async {
    if (!_myApptsLoaded) isLoading.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.getMyAppointments();
      final list = res['data'] as List<dynamic>;
      appointments.value =
          list.map((e) => AppointmentModel.fromJson(e)).toList();
      _myApptsLoaded = true;
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchPendingAppointments() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.getPendingAppointments();
      final list = res['data'] as List<dynamic>;
      pendingAppointments.value =
          list.map((e) => AppointmentModel.fromJson(e)).toList();
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchAllAppointments() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.getAllAppointments();
      final list = res['data'] as List<dynamic>;
      appointments.value =
          list.map((e) => AppointmentModel.fromJson(e)).toList();
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchAppointmentById(String id) async {
    isDetailLoading.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.getAppointmentById(id);
      selectedAppointment.value = AppointmentModel.fromJson(res['data']);
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isDetailLoading.value = false;
    }
  }

  Future<void> createAppointment({required String scheduledAt}) async {
    isSubmitting.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.createAppointment(
        scheduledAt: scheduledAt,
        symptoms: symptoms.value,
        severity: severity.value,
        duration: duration.value,
        notes: notes.value.isEmpty ? null : notes.value,
      );

      final appointment = AppointmentModel.fromJson(res['data']);
      selectedAppointment.value = appointment;

      Get.toNamed(AppRoutes.payment);
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> approveAppointment(String id) async {
    isSubmitting.value = true;
    errorMessage.value = '';

    try {
      await _repository.approveAppointment(id);
      await Future.wait([fetchPendingAppointments(), fetchAllAppointments()]);
      Get.snackbar(
        'Approved',
        'Appointment approved.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> declineAppointment(String id) async {
    isSubmitting.value = true;
    errorMessage.value = '';

    try {
      await _repository.declineAppointment(id);
      await fetchPendingAppointments();
      Get.snackbar(
        'Declined',
        'Appointment declined.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> cancelAppointment(String id) async {
    isSubmitting.value = true;
    errorMessage.value = '';

    try {
      await _repository.cancelAppointment(id);
      await fetchMyAppointments();
      Get.snackbar(
        'Cancelled',
        'Appointment cancelled.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> completeAppointment(String id) async {
    isSubmitting.value = true;
    errorMessage.value = '';

    try {
      await _repository.completeAppointment(id);
      if (selectedAppointment.value?.id == id) {
        await fetchAppointmentById(id);
      }
      await fetchAllAppointments();
      Get.snackbar(
        'Completed',
        'Appointment marked as completed.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  void setSymptoms(String value) => symptoms.value = value;
  void setSeverity(int value) => severity.value = value;
  void setDuration(String value) => duration.value = value;
  void setNotes(String value) => notes.value = value;

  void clearTriageForm() {
    symptoms.value = '';
    severity.value = 5;
    duration.value = '';
    notes.value = '';
  }

  String _parseError(dynamic e) {
    try {
      if (e is DioException) {
        return e.response?.data['message'] ?? 'Something went wrong.';
      }
      return e.toString();
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }
}

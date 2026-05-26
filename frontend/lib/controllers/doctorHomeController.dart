import 'package:get/get.dart';
import '../data/repositories/doctorRepository.dart';
import '../data/repositories/appointmentRepository.dart';
import '../data/repositories/prescriptionRepository.dart';
import '../data/repositories/homeRepository.dart';
import '../data/models/doctorServiceModel.dart';
import '../data/models/appointmentModel.dart';

class DoctorHomeController extends GetxController {
  final DoctorRepository _doctorRepository = DoctorRepository();
  final AppointmentRepository _appointmentRepository = AppointmentRepository();
  final PrescriptionRepository _prescriptionRepository =
      PrescriptionRepository();
  final HomeRepository _homeRepository = HomeRepository();

  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;

  final services = <DoctorServiceModel>[].obs;
  final pendingAppointments = <AppointmentModel>[].obs;
  final allAppointments = <AppointmentModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    getServices();
  }

  Future<void> fetchDashboard() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      await _homeRepository.getDoctorHome();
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
      final res = await _appointmentRepository.getPendingAppointments();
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
      final res = await _appointmentRepository.getAllAppointments();
      final list = res['data'] as List<dynamic>;
      allAppointments.value =
          list.map((e) => AppointmentModel.fromJson(e)).toList();
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> approveAppointment(String id) async {
    isSubmitting.value = true;
    errorMessage.value = '';
    try {
      await _appointmentRepository.approveAppointment(id);
      await fetchPendingAppointments();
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
      await _appointmentRepository.declineAppointment(id);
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

  Future<void> writePrescription(
    String appointmentId,
    Map<String, dynamic> data,
  ) async {
    isSubmitting.value = true;
    errorMessage.value = '';
    try {
      await _prescriptionRepository.createPrescription(
        appointmentId: appointmentId,
        diagnosis: data['diagnosis'],
        instructions: data['instructions'],
        medications:
            List<Map<String, dynamic>>.from(data['medications'] ?? []),
      );
      Get.snackbar(
        'Success',
        'Prescription sent.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> updateAvailability(List<Map<String, dynamic>> slots) async {
    isSubmitting.value = true;
    errorMessage.value = '';
    try {
      await _doctorRepository.updateAvailability(slots);
      Get.snackbar(
        'Success',
        'Availability updated.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    isSubmitting.value = true;
    errorMessage.value = '';
    try {
      await _doctorRepository.updateProfile(data);
      Get.snackbar(
        'Success',
        'Profile updated.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> getServices() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final res = await _doctorRepository.getServices();
      final list = res['data'] as List<dynamic>;
      services.value =
          list.map((e) => DoctorServiceModel.fromJson(e)).toList();
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> createService(Map<String, dynamic> data) async {
    isSubmitting.value = true;
    errorMessage.value = '';
    try {
      await _doctorRepository.createService(data);
      await getServices();
      Get.snackbar(
        'Added',
        'Service added successfully.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> updateService(String id, Map<String, dynamic> data) async {
    isSubmitting.value = true;
    errorMessage.value = '';
    try {
      await _doctorRepository.updateService(id, data);
      await getServices();
      Get.snackbar(
        'Updated',
        'Service updated.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> deleteService(String id) async {
    isSubmitting.value = true;
    errorMessage.value = '';
    try {
      await _doctorRepository.deleteService(id);
      services.removeWhere((s) => s.id == id);
      Get.snackbar(
        'Deleted',
        'Service removed.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  String _parseError(dynamic e) {
    try {
      return e.response?.data['message'] ?? 'Something went wrong.';
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }
}

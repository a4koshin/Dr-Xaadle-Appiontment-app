import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../data/repositories/renewalRepository.dart';

class RenewalController extends GetxController {
  final RenewalRepository _repository = RenewalRepository();

  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;
  final pendingRenewals = <Map<String, dynamic>>[].obs;

  Future<bool> requestRenewal({
    required String prescriptionId,
    String? patientNote,
  }) async {
    isSubmitting.value = true;
    errorMessage.value = '';
    try {
      await _repository.requestRenewal(
        prescriptionId: prescriptionId,
        patientNote: patientNote,
      );
      Get.snackbar(
        'Request Sent',
        'Your doctor will review your renewal request.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return true;
    } catch (e) {
      errorMessage.value = _parseError(e);
      Get.snackbar('Error', errorMessage.value, snackPosition: SnackPosition.BOTTOM);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> fetchPending() async {
    isLoading.value = true;
    try {
      final res = await _repository.getPending();
      pendingRenewals.value = (res['data'] as List<dynamic>)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> approve(String id) async {
    isSubmitting.value = true;
    try {
      await _repository.approve(id);
      await fetchPending();
      Get.snackbar('Approved', 'Renewal prescription issued.', snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('Error', _parseError(e), snackPosition: SnackPosition.BOTTOM);
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> decline(String id) async {
    isSubmitting.value = true;
    try {
      await _repository.decline(id);
      await fetchPending();
      Get.snackbar('Declined', 'Renewal request declined.', snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('Error', _parseError(e), snackPosition: SnackPosition.BOTTOM);
    } finally {
      isSubmitting.value = false;
    }
  }

  String _parseError(dynamic e) {
    if (e is DioException) {
      return e.response?.data['message']?.toString() ?? 'Something went wrong.';
    }
    return 'Something went wrong.';
  }
}

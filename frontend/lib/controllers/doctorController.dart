import 'package:get/get.dart';
import '../data/repositories/doctorRepository.dart';
import '../data/models/userModel.dart';

class DoctorController extends GetxController {
  final DoctorRepository _repository = DoctorRepository();

  final isLoading = false.obs;
  final isSlotsLoading = false.obs;
  final isUpdating = false.obs;
  final isUploadingAvatar = false.obs;
  final errorMessage = ''.obs;

  final doctorProfile = Rxn<UserModel>();
  final availableSlots = <Map<String, dynamic>>[].obs;
  final selectedDate = ''.obs;
  final selectedSlot = ''.obs;

  @override
  void onInit() {
    super.onInit();
  }

  Future<void> fetchDoctorProfile() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.getProfile();
      doctorProfile.value = UserModel.fromJson(res['data']);
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchAvailableSlots(String date) async {
    isSlotsLoading.value = true;
    errorMessage.value = '';
    selectedDate.value = date;
    availableSlots.clear();

    try {
      final res = await _repository.getAvailableSlots(date);
      final slots = res['data']['slots'] as List<dynamic>;
      availableSlots.value = slots
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSlotsLoading.value = false;
    }
  }

  void selectSlot(String time) {
    selectedSlot.value = time;
  }

  Future<bool> updateAvailability(List<Map<String, dynamic>> slots) async {
    isUpdating.value = true;
    errorMessage.value = '';

    try {
      await _repository.updateAvailability(slots);
      await fetchDoctorProfile();
      Get.snackbar(
        'Saved',
        'Schedule updated successfully.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return true;
    } catch (e) {
      errorMessage.value = _parseError(e);
      return false;
    } finally {
      isUpdating.value = false;
    }
  }

  Future<bool> uploadAvatar(String filePath) async {
    isUploadingAvatar.value = true;
    errorMessage.value = '';

    try {
      final url = await _repository.uploadAvatar(filePath);
      await _repository.updateProfile({'avatarUrl': url});
      await fetchDoctorProfile();
      Get.snackbar(
        'Photo Updated',
        'Your profile photo is now visible to patients.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return true;
    } catch (e) {
      errorMessage.value = _parseError(e);
      Get.snackbar(
        'Upload Failed',
        errorMessage.value,
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    } finally {
      isUploadingAvatar.value = false;
    }
  }

  Future<bool> updateProfile(Map<String, dynamic> data) async {
    isUpdating.value = true;
    errorMessage.value = '';

    try {
      await _repository.updateProfile(data);
      await fetchDoctorProfile();
      Get.snackbar(
        'Saved',
        'Profile updated successfully.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return true;
    } catch (e) {
      errorMessage.value = _parseError(e);
      return false;
    } finally {
      isUpdating.value = false;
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

import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../data/models/healthProfileModel.dart';
import '../data/repositories/healthProfileRepository.dart';

class HealthProfileController extends GetxController {
  final HealthProfileRepository _repository = HealthProfileRepository();

  final isLoading = false.obs;
  final isSaving = false.obs;
  final errorMessage = ''.obs;
  final profile = Rxn<HealthProfileModel>();

  @override
  void onInit() {
    super.onInit();
    fetchProfile();
  }

  Future<void> fetchProfile() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final res = await _repository.getMyProfile();
      profile.value = HealthProfileModel.fromJson(res['data']);
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> saveProfile({
    int? age,
    String? bloodType,
    String? allergies,
    String? chronicConditions,
  }) async {
    isSaving.value = true;
    errorMessage.value = '';
    try {
      final res = await _repository.updateMyProfile({
        'age': age,
        'bloodType': bloodType ?? '',
        'allergies': allergies ?? '',
        'chronicConditions': chronicConditions ?? '',
      });
      profile.value = HealthProfileModel.fromJson(res['data']);
      return true;
    } catch (e) {
      errorMessage.value = _parseError(e);
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  String _parseError(dynamic e) {
    if (e is DioException) {
      return e.response?.data['message']?.toString() ?? 'Something went wrong.';
    }
    return 'Something went wrong.';
  }
}

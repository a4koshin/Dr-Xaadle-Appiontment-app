import '../../core/network/apiClient.dart';
import '../../core/network/apiEndpoints.dart';

class HealthProfileRepository {
  Future<Map<String, dynamic>> getMyProfile() async {
    final response = await ApiClient.dio.get(ApiEndpoints.healthProfileMe);
    return response.data;
  }

  Future<Map<String, dynamic>> updateMyProfile(Map<String, dynamic> data) async {
    final response = await ApiClient.dio.patch(
      ApiEndpoints.healthProfileMe,
      data: data,
    );
    return response.data;
  }

  Future<Map<String, dynamic>> getPatientProfile(String patientId) async {
    final response = await ApiClient.dio.get(
      ApiEndpoints.healthProfilePatient(patientId),
    );
    return response.data;
  }
}

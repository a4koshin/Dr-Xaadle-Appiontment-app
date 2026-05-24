import '../../core/network/apiClient.dart';
import '../../core/network/apiEndpoints.dart';

class DoctorRepository {
  Future<Map<String, dynamic>> getProfile() async {
    final response = await ApiClient.dio.get(ApiEndpoints.doctorProfile);
    return response.data;
  }

  Future<Map<String, dynamic>> getAvailableSlots(String date) async {
    final response = await ApiClient.dio.get(
      ApiEndpoints.doctorSlots,
      queryParameters: {'date': date},
    );
    return response.data;
  }

  Future<Map<String, dynamic>> updateAvailability(
      List<Map<String, dynamic>> slots) async {
    final response = await ApiClient.dio.put(
      ApiEndpoints.doctorAvailability,
      data: {'slots': slots},
    );
    return response.data;
  }

  Future<Map<String, dynamic>> updateProfile(
      Map<String, dynamic> data) async {
    final response = await ApiClient.dio.patch(
      ApiEndpoints.updateDoctorProfile,
      data: data,
    );
    return response.data;
  }
}
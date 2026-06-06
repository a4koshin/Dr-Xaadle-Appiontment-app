import 'package:dio/dio.dart';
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
    List<Map<String, dynamic>> slots,
  ) async {
    final response = await ApiClient.dio.put(
      ApiEndpoints.doctorAvailability,
      data: {'slots': slots},
    );
    return response.data;
  }

  Future<String> uploadAvatar(String filePath) async {
    final fileName = filePath.split('/').last;
    final formData = FormData.fromMap({
      'avatar': await MultipartFile.fromFile(
        filePath,
        filename: fileName,
      ),
    });
    final response = await ApiClient.dio.post(
      ApiEndpoints.uploadAvatar,
      data: formData,
    );
    return response.data['data']['url'] as String;
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    final response = await ApiClient.dio.patch(
      ApiEndpoints.updateDoctorProfile,
      data: data,
    );
    return response.data;
  }

  Future<Map<String, dynamic>> getServices() async {
    final response = await ApiClient.dio.get(ApiEndpoints.doctorServices);
    return response.data;
  }

  Future<Map<String, dynamic>> createService(Map<String, dynamic> data) async {
    final response = await ApiClient.dio.post(
      ApiEndpoints.doctorServices,
      data: data,
    );
    return response.data;
  }

  Future<Map<String, dynamic>> updateService(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await ApiClient.dio.patch(
      ApiEndpoints.updateService(id),
      data: data,
    );
    return response.data;
  }

  Future<Map<String, dynamic>> deleteService(String id) async {
    final response = await ApiClient.dio.delete(ApiEndpoints.deleteService(id));
    return response.data;
  }
}

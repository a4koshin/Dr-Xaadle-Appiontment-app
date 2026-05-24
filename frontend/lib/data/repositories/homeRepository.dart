import '../../core/network/apiClient.dart';
import '../../core/network/apiEndpoints.dart';

class HomeRepository {
  Future<Map<String, dynamic>> getPatientHome() async {
    final response = await ApiClient.dio.get(ApiEndpoints.patientHome);
    return response.data;
  }

  Future<Map<String, dynamic>> getDoctorHome() async {
    final response = await ApiClient.dio.get(ApiEndpoints.doctorHome);
    return response.data;
  }
}
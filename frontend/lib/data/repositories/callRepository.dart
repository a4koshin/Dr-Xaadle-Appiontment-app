import '../../core/network/apiClient.dart';
import '../../core/network/apiEndpoints.dart';

class CallRepository {
  Future<Map<String, dynamic>> getCallToken(String appointmentId) async {
    final response = await ApiClient.dio.get(
      ApiEndpoints.callToken(appointmentId),
    );
    return response.data;
  }
}
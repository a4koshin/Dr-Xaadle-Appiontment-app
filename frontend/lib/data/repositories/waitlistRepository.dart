import '../../core/network/apiClient.dart';
import '../../core/network/apiEndpoints.dart';

class WaitlistRepository {
  Future<Map<String, dynamic>> join(String date) async {
    final response = await ApiClient.dio.post(
      ApiEndpoints.waitlist,
      data: {'date': date},
    );
    return response.data;
  }

  Future<void> leave(String date) async {
    await ApiClient.dio.delete(ApiEndpoints.waitlistLeave(date));
  }

  Future<Map<String, dynamic>> getStatus(String date) async {
    final response = await ApiClient.dio.get(
      ApiEndpoints.waitlistStatus,
      queryParameters: {'date': date},
    );
    return response.data;
  }
}

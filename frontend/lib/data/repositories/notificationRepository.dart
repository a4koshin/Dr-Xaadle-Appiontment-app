import '../../core/network/apiClient.dart';
import '../../core/network/apiEndpoints.dart';

class NotificationRepository {
  Future<Map<String, dynamic>> getNotifications() async {
    final response = await ApiClient.dio.get(ApiEndpoints.notifications);
    return response.data;
  }

  Future<void> markAllRead() async {
    await ApiClient.dio.patch(ApiEndpoints.markNotificationsRead);
  }
}

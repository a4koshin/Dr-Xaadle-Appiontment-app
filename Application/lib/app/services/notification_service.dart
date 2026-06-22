import '../models/notification_model.dart';
import 'api_client.dart';
import 'api_response_parser.dart';

/// Notification API calls.
class NotificationService {
  NotificationService({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<NotificationModel>> getNotifications() async {
    final response = await _apiClient.dio.get('/notifications/');
    final list = ApiResponseParser.readList(response.data);
    final result = <NotificationModel>[];

    for (final item in list) {
      if (item is Map<String, dynamic>) {
        result.add(NotificationModel.fromJson(item));
      }
    }

    return result;
  }

  Future<void> markAllAsRead() async {
    await _apiClient.dio.patch('/notifications/read-all');
  }

  Future<void> markAsRead(String notificationId) async {
    await _apiClient.dio.patch('/notifications/$notificationId/read');
  }
}

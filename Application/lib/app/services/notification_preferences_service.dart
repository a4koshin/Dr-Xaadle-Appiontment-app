import '../models/notification_preferences_model.dart';
import 'api_client.dart';
import 'api_response_parser.dart';

/// Notification preferences API.
class NotificationPreferencesService {
  NotificationPreferencesService({required this._apiClient});

  final ApiClient _apiClient;

  Future<NotificationPreferencesModel> getMyPreferences() async {
    final response = await _apiClient.dio.get('/notification-preferences/me');
    final data = ApiResponseParser.readMap(response.data);
    return NotificationPreferencesModel.fromJson(data);
  }

  Future<NotificationPreferencesModel> updateMyPreferences(
    Map<String, bool> changes,
  ) async {
    final response = await _apiClient.dio.patch(
      '/notification-preferences/me',
      data: changes,
    );
    final data = ApiResponseParser.readMap(response.data);
    return NotificationPreferencesModel.fromJson(data);
  }
}

import 'api_client.dart';
import 'api_response_parser.dart';

/// Call API calls: Agora token and end call.
class CallService {
  CallService({required ApiClient apiClient}) : apiClient = apiClient;

  final ApiClient apiClient;

  Future<Map<String, dynamic>> getCallToken(String appointmentId) async {
    final response = await apiClient.dio.get('/calls/token/$appointmentId');
    return ApiResponseParser.readMap(response.data);
  }

  Future<Map<String, dynamic>> endCall(String appointmentId) async {
    final response = await apiClient.dio.post('/calls/end/$appointmentId');
    return ApiResponseParser.readMap(response.data);
  }
}

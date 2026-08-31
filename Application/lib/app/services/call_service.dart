import 'api_client.dart';
import 'api_response_parser.dart';
import '../models/audio_call_model.dart';

/// Agora video tokens plus WebRTC ICE config and audio-call history.
class CallService {
  CallService({required this.apiClient});

  final ApiClient apiClient;

  Future<Map<String, dynamic>> getCallToken(String appointmentId) async {
    final response = await apiClient.dio.get('/calls/token/$appointmentId');
    return ApiResponseParser.readMap(response.data);
  }

  Future<Map<String, dynamic>> endCall(String appointmentId) async {
    final response = await apiClient.dio.post('/calls/end/$appointmentId');
    return ApiResponseParser.readMap(response.data);
  }

  Future<List<Map<String, dynamic>>> getIceServers() async {
    final response = await apiClient.dio.get('/calls/ice-servers');
    final data = ApiResponseParser.readMap(response.data);
    final servers = data['iceServers'];
    if (servers is! List) {
      return const [];
    }
    return [
      for (final item in servers)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  Future<List<AudioCallModel>> getHistory() async {
    final response = await apiClient.dio.get('/calls/history');
    final list = ApiResponseParser.readList(response.data);
    return list
        .whereType<Map<String, dynamic>>()
        .map(AudioCallModel.fromJson)
        .toList();
  }
}

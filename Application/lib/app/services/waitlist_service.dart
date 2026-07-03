import '../models/waitlist_entry_model.dart';
import 'api_client.dart';
import 'api_response_parser.dart';

/// Slot waitlist API calls.
class WaitlistService {
  WaitlistService({required this._apiClient});

  final ApiClient _apiClient;

  Future<WaitlistEntryModel> join({
    required String date,
    String? notes,
  }) async {
    final body = <String, dynamic>{'date': date};
    if (notes != null && notes.isNotEmpty) {
      body['notes'] = notes;
    }

    final response = await _apiClient.dio.post('/waitlist', data: body);
    final data = ApiResponseParser.readMap(response.data);
    return WaitlistEntryModel.fromJson(data);
  }

  Future<void> leave(String date) async {
    await _apiClient.dio.delete('/waitlist/$date');
  }

  Future<bool> getStatus(String date) async {
    final response = await _apiClient.dio.get(
      '/waitlist/status',
      queryParameters: {'date': date},
    );
    final data = ApiResponseParser.readMap(response.data);
    return data['onWaitlist'] == true;
  }

  Future<List<WaitlistEntryModel>> getMyWaitlist() async {
    final response = await _apiClient.dio.get('/waitlist/my');
    final list = ApiResponseParser.readList(response.data);
    final result = <WaitlistEntryModel>[];

    for (final item in list) {
      if (item is Map<String, dynamic>) {
        result.add(WaitlistEntryModel.fromJson(item));
      }
    }

    return result;
  }
}

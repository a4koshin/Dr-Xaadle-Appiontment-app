import '../models/health_profile_model.dart';
import 'api_client.dart';
import 'api_response_parser.dart';

/// Patient health profile API.
class HealthProfileService {
  HealthProfileService({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<HealthProfileModel?> getMyProfile() async {
    final response = await _apiClient.dio.get('/health-profile/me');
    final data = ApiResponseParser.readData(response.data);

    if (data == null) {
      return null;
    }

    if (data is! Map<String, dynamic>) {
      return null;
    }

    return HealthProfileModel.fromJson(data);
  }

  Future<HealthProfileModel> upsertMyProfile({
    int? age,
    String? bloodType,
    String? weight,
    String? height,
    String? allergies,
    String? chronicConditions,
  }) async {
    final response = await _apiClient.dio.patch(
      '/health-profile/me',
      data: {
        'age': age,
        'bloodType': bloodType,
        'weight': weight,
        'height': height,
        'allergies': allergies,
        'chronicConditions': chronicConditions,
      },
    );
    final data = ApiResponseParser.readMap(response.data);
    return HealthProfileModel.fromJson(data);
  }
}

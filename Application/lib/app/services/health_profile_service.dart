import '../models/health_profile_model.dart';
import 'api_client.dart';
import 'api_response_parser.dart';

/// Patient health profile API.
class HealthProfileService {
  HealthProfileService({required this._apiClient});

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
    String? gender,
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
        'gender': gender,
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

  Future<HealthProfileModel?> getPatientProfile(String patientId) async {
    final response = await _apiClient.dio.get('/health-profile/$patientId');
    final data = ApiResponseParser.readData(response.data);

    if (data == null) {
      return null;
    }

    if (data is! Map<String, dynamic>) {
      return null;
    }

    return HealthProfileModel.fromJson(data);
  }
}

import 'package:dio/dio.dart';

import 'api_client.dart';
import 'api_response_parser.dart';

/// Upload API calls (Cloudinary via backend).
class UploadService {
  UploadService({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<String> uploadAvatar(String filePath) async {
    final formData = FormData.fromMap({
      'avatar': await MultipartFile.fromFile(filePath),
    });

    final response = await _apiClient.dio.post(
      '/upload/avatar',
      data: formData,
    );

    final data = ApiResponseParser.readMap(response.data);
    return data['url'] as String;
  }
}

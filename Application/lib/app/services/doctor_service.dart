import '../models/availability_model.dart';
import '../models/doctor_model.dart';
import '../models/doctor_service_model.dart';
import '../models/user_model.dart';
import 'api_client.dart';
import 'api_response_parser.dart';

/// Doctor API calls: profile, slots, availability, services.
class DoctorService {
  DoctorService({required this._apiClient});

  final ApiClient _apiClient;

  Future<UserModel> getProfile() async {
    final response = await _apiClient.dio.get('/doctor/profile');
    final data = ApiResponseParser.readMap(response.data);
    return UserModel.fromJson(data);
  }

  Future<Map<String, dynamic>> getAvailableSlots(String date) async {
    final response = await _apiClient.dio.get(
      '/doctor/slots',
      queryParameters: {
        'date': date,
      },
    );
    return ApiResponseParser.readMap(response.data);
  }

  Future<List<AvailabilityModel>> updateAvailability(
    List<Map<String, dynamic>> slots,
  ) async {
    final response = await _apiClient.dio.put(
      '/doctor/availability',
      data: {
        'slots': slots,
      },
    );

    final list = ApiResponseParser.readList(response.data);
    final result = <AvailabilityModel>[];

    for (final item in list) {
      if (item is Map<String, dynamic>) {
        result.add(AvailabilityModel.fromJson(item));
      }
    }

    return result;
  }

  Future<DoctorModel> updateProfile(Map<String, dynamic> body) async {
    final response = await _apiClient.dio.patch('/doctor/profile', data: body);
    final data = ApiResponseParser.readMap(response.data);
    return DoctorModel.fromJson(data);
  }

  Future<DoctorModel> updateAcceptingStatus(bool isAccepting) async {
    final response = await _apiClient.dio.patch(
      '/doctor/status',
      data: {'isAcceptingConsultations': isAccepting},
    );
    final data = ApiResponseParser.readMap(response.data);
    return DoctorModel.fromJson(data);
  }

  Future<List<DoctorServiceModel>> getServices() async {
    final response = await _apiClient.dio.get('/doctor/services');
    final list = ApiResponseParser.readList(response.data);
    final result = <DoctorServiceModel>[];

    for (final item in list) {
      if (item is Map<String, dynamic>) {
        result.add(DoctorServiceModel.fromJson(item));
      }
    }

    return result;
  }

  Future<DoctorServiceModel> createService({
    required String title,
    required int durationMin,
    String? description,
  }) async {
    final body = <String, dynamic>{
      'title': title,
      'durationMin': durationMin,
    };

    if (description != null && description.isNotEmpty) {
      body['description'] = description;
    }

    final response = await _apiClient.dio.post('/doctor/services', data: body);
    final data = ApiResponseParser.readMap(response.data);
    return DoctorServiceModel.fromJson(data);
  }

  Future<DoctorServiceModel> updateService(
    String serviceId,
    Map<String, dynamic> body,
  ) async {
    final response = await _apiClient.dio.patch(
      '/doctor/services/$serviceId',
      data: body,
    );
    final data = ApiResponseParser.readMap(response.data);
    return DoctorServiceModel.fromJson(data);
  }

  Future<void> deleteService(String serviceId) async {
    await _apiClient.dio.delete('/doctor/services/$serviceId');
  }
}

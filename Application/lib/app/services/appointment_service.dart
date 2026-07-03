import '../models/appointment_model.dart';
import 'api_client.dart';
import 'api_response_parser.dart';

/// Appointment API calls.
class AppointmentService {
  AppointmentService({required this._apiClient});

  final ApiClient _apiClient;

  Future<AppointmentModel> bookAppointment({
    required String scheduledAt,
    required String symptoms,
    required int severity,
    required String duration,
    String? notes,
  }) async {
    final body = <String, dynamic>{
      'scheduledAt': scheduledAt,
      'symptoms': symptoms,
      'severity': severity,
      'duration': duration,
    };

    if (notes != null && notes.isNotEmpty) {
      body['notes'] = notes;
    }

    final response = await _apiClient.dio.post('/appointments/', data: body);
    final data = ApiResponseParser.readMap(response.data);
    return AppointmentModel.fromJson(data);
  }

  Future<List<AppointmentModel>> getMyAppointments() async {
    final response = await _apiClient.dio.get('/appointments/my');
    return _parseAppointmentList(response.data);
  }

  Future<List<AppointmentModel>> getPendingAppointments() async {
    final response = await _apiClient.dio.get('/appointments/pending');
    return _parseAppointmentList(response.data);
  }

  Future<List<AppointmentModel>> getAllAppointments() async {
    final response = await _apiClient.dio.get('/appointments/all');
    return _parseAppointmentList(response.data);
  }

  Future<AppointmentModel> getAppointmentById(String appointmentId) async {
    final response = await _apiClient.dio.get('/appointments/$appointmentId');
    final data = ApiResponseParser.readMap(response.data);
    return AppointmentModel.fromJson(data);
  }

  Future<AppointmentModel> approveAppointment(String appointmentId) async {
    final response = await _apiClient.dio.patch(
      '/appointments/$appointmentId/approve',
    );
    final data = ApiResponseParser.readMap(response.data);
    return AppointmentModel.fromJson(data);
  }

  Future<AppointmentModel> declineAppointment(String appointmentId) async {
    final response = await _apiClient.dio.patch(
      '/appointments/$appointmentId/decline',
    );
    final data = ApiResponseParser.readMap(response.data);
    return AppointmentModel.fromJson(data);
  }

  Future<AppointmentModel> cancelAppointment(
    String appointmentId, {
    String? reason,
  }) async {
    final body = <String, dynamic>{};
    if (reason != null && reason.isNotEmpty) {
      body['reason'] = reason;
    }

    final response = await _apiClient.dio.patch(
      '/appointments/$appointmentId/cancel',
      data: body,
    );
    final data = ApiResponseParser.readMap(response.data);
    return AppointmentModel.fromJson(data);
  }

  Future<AppointmentModel> completeAppointment(String appointmentId) async {
    final response = await _apiClient.dio.patch(
      '/appointments/$appointmentId/complete',
    );
    final data = ApiResponseParser.readMap(response.data);
    return AppointmentModel.fromJson(data);
  }

  Future<AppointmentModel> rescheduleAppointment({
    required String appointmentId,
    required String scheduledAt,
  }) async {
    final response = await _apiClient.dio.patch(
      '/appointments/$appointmentId/reschedule',
      data: {
        'scheduledAt': scheduledAt,
      },
    );
    final data = ApiResponseParser.readMap(response.data);
    return AppointmentModel.fromJson(data);
  }

  List<AppointmentModel> _parseAppointmentList(dynamic responseBody) {
    final list = ApiResponseParser.readList(responseBody);
    final result = <AppointmentModel>[];

    for (final item in list) {
      if (item is Map<String, dynamic>) {
        result.add(AppointmentModel.fromJson(item));
      }
    }

    return result;
  }
}

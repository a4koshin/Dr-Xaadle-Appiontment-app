import '../../core/network/apiClient.dart';
import '../../core/network/apiEndpoints.dart';

class AppointmentRepository {
  Future<Map<String, dynamic>> createAppointment({
    required String scheduledAt,
    required String symptoms,
    required int severity,
    required String duration,
    String? notes,
  }) async {
    final response = await ApiClient.dio.post(
      ApiEndpoints.createAppointment,
      data: {
        'scheduledAt': scheduledAt,
        'symptoms': symptoms,
        'severity': severity,
        'duration': duration,
        if (notes != null) 'notes': notes,
      },
    );
    return response.data;
  }

  Future<Map<String, dynamic>> getMyAppointments() async {
    final response = await ApiClient.dio.get(ApiEndpoints.myAppointments);
    return response.data;
  }

  Future<Map<String, dynamic>> getPendingAppointments() async {
    final response = await ApiClient.dio.get(ApiEndpoints.pendingAppointments);
    return response.data;
  }

  Future<Map<String, dynamic>> getAllAppointments() async {
    final response = await ApiClient.dio.get(ApiEndpoints.allAppointments);
    return response.data;
  }

  Future<Map<String, dynamic>> getAppointmentById(String id) async {
    final response =
        await ApiClient.dio.get(ApiEndpoints.appointmentById(id));
    return response.data;
  }

  Future<Map<String, dynamic>> approveAppointment(String id) async {
    final response =
        await ApiClient.dio.patch(ApiEndpoints.approveAppointment(id));
    return response.data;
  }

  Future<Map<String, dynamic>> declineAppointment(String id) async {
    final response =
        await ApiClient.dio.patch(ApiEndpoints.declineAppointment(id));
    return response.data;
  }

  Future<Map<String, dynamic>> cancelAppointment(String id) async {
    final response =
        await ApiClient.dio.patch(ApiEndpoints.cancelAppointment(id));
    return response.data;
  }

  Future<Map<String, dynamic>> completeAppointment(String id) async {
    final response =
        await ApiClient.dio.patch(ApiEndpoints.completeAppointment(id));
    return response.data;
  }

  Future<Map<String, dynamic>> getPatientHistory(String patientId) async {
    final response =
        await ApiClient.dio.get(ApiEndpoints.patientHistory(patientId));
    return response.data;
  }
}

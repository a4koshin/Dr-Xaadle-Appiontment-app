import '../../core/network/apiClient.dart';
import '../../core/network/apiEndpoints.dart';

class PrescriptionRepository {
  Future<Map<String, dynamic>> createPrescription({
    required String appointmentId,
    required String diagnosis,
    String? instructions,
    required List<Map<String, dynamic>> medications,
  }) async {
    final response = await ApiClient.dio.post(
      ApiEndpoints.createPrescription(appointmentId),
      data: {
        'diagnosis': diagnosis,
        if (instructions != null) 'instructions': instructions,
        'medications': medications,
      },
    );
    return response.data;
  }

  Future<Map<String, dynamic>> getPrescription(String appointmentId) async {
    final response = await ApiClient.dio.get(
      ApiEndpoints.getPrescription(appointmentId),
    );
    return response.data;
  }
}

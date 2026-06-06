import '../../core/network/apiClient.dart';
import '../../core/network/apiEndpoints.dart';

class RenewalRepository {
  Future<Map<String, dynamic>> requestRenewal({
    required String prescriptionId,
    String? patientNote,
  }) async {
    final response = await ApiClient.dio.post(
      ApiEndpoints.prescriptionRenewals,
      data: {
        'prescriptionId': prescriptionId,
        if (patientNote != null) 'patientNote': patientNote,
      },
    );
    return response.data;
  }

  Future<Map<String, dynamic>> getPending() async {
    final response = await ApiClient.dio.get(
      ApiEndpoints.prescriptionRenewalsPending,
    );
    return response.data;
  }

  Future<Map<String, dynamic>> approve(String id, {String? doctorNote}) async {
    final response = await ApiClient.dio.patch(
      ApiEndpoints.approveRenewal(id),
      data: {if (doctorNote != null) 'doctorNote': doctorNote},
    );
    return response.data;
  }

  Future<Map<String, dynamic>> decline(String id, {String? doctorNote}) async {
    final response = await ApiClient.dio.patch(
      ApiEndpoints.declineRenewal(id),
      data: {if (doctorNote != null) 'doctorNote': doctorNote},
    );
    return response.data;
  }
}

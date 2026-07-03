import '../models/renewal_request_model.dart';
import 'api_client.dart';
import 'api_response_parser.dart';

/// Prescription renewal request API calls.
class RenewalService {
  RenewalService({required this._apiClient});

  final ApiClient _apiClient;

  Future<RenewalRequestModel> createRenewal({
    required String prescriptionId,
    String? patientNote,
  }) async {
    final body = <String, dynamic>{'prescriptionId': prescriptionId};
    if (patientNote != null && patientNote.isNotEmpty) {
      body['patientNote'] = patientNote;
    }

    final response = await _apiClient.dio.post(
      '/prescription-renewals',
      data: body,
    );
    final data = ApiResponseParser.readMap(response.data);
    return RenewalRequestModel.fromJson(data);
  }

  Future<List<RenewalRequestModel>> getMyRenewals() async {
    final response = await _apiClient.dio.get('/prescription-renewals/my');
    return _parseList(response.data);
  }

  Future<List<RenewalRequestModel>> getPendingRenewals() async {
    final response = await _apiClient.dio.get(
      '/prescription-renewals/pending',
    );
    return _parseList(response.data);
  }

  Future<RenewalRequestModel> approveRenewal(
    String requestId, {
    String? doctorNote,
  }) async {
    final body = <String, dynamic>{};
    if (doctorNote != null && doctorNote.isNotEmpty) {
      body['doctorNote'] = doctorNote;
    }

    final response = await _apiClient.dio.patch(
      '/prescription-renewals/$requestId/approve',
      data: body,
    );
    final data = ApiResponseParser.readMap(response.data);
    return RenewalRequestModel.fromJson(
      data['request'] as Map<String, dynamic>,
    );
  }

  Future<RenewalRequestModel> declineRenewal(
    String requestId, {
    String? doctorNote,
  }) async {
    final body = <String, dynamic>{};
    if (doctorNote != null && doctorNote.isNotEmpty) {
      body['doctorNote'] = doctorNote;
    }

    final response = await _apiClient.dio.patch(
      '/prescription-renewals/$requestId/decline',
      data: body,
    );
    final data = ApiResponseParser.readMap(response.data);
    return RenewalRequestModel.fromJson(data);
  }

  List<RenewalRequestModel> _parseList(dynamic responseBody) {
    final list = ApiResponseParser.readList(responseBody);
    final result = <RenewalRequestModel>[];

    for (final item in list) {
      if (item is Map<String, dynamic>) {
        result.add(RenewalRequestModel.fromJson(item));
      }
    }

    return result;
  }
}

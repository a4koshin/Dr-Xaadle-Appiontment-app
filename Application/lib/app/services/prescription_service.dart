import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/prescription_model.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'api_response_parser.dart';

/// Prescription API calls.
class PrescriptionService {
  PrescriptionService({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<PrescriptionModel> getPrescription(String appointmentId) async {
    final response = await _apiClient.dio.get(
      '/prescriptions/$appointmentId',
    );
    final data = ApiResponseParser.readMap(response.data);
    return PrescriptionModel.fromJson(data);
  }

  Future<PrescriptionModel> createPrescription({
    required String appointmentId,
    required String diagnosis,
    String? instructions,
    required List<Map<String, dynamic>> medications,
  }) async {
    final body = <String, dynamic>{
      'diagnosis': diagnosis,
      'medications': medications,
    };

    if (instructions != null && instructions.isNotEmpty) {
      body['instructions'] = instructions;
    }

    final response = await _apiClient.dio.post(
      '/prescriptions/$appointmentId',
      data: body,
    );
    final data = ApiResponseParser.readMap(response.data);
    return PrescriptionModel.fromJson(data);
  }

  Future<Uint8List> downloadPdf(String appointmentId) async {
    final response = await _apiClient.dio.get<List<int>>(
      '/prescriptions/$appointmentId/pdf',
      options: Options(
        responseType: ResponseType.bytes,
      ),
    );

    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw ApiException('PDF file is empty.');
    }

    return Uint8List.fromList(bytes);
  }
}

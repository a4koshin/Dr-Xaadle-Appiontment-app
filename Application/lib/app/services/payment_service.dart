import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/payment_model.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'api_response_parser.dart';

/// Payment API calls.
class PaymentService {
  PaymentService({required this._apiClient});

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> initiatePayment({
    required String appointmentId,
    required String method,
    required String phone,
  }) async {
    final response = await _apiClient.dio.post(
      '/payments/initiate',
      data: {
        'appointmentId': appointmentId,
        'method': method,
        'phone': phone,
      },
    );
    return ApiResponseParser.readMap(response.data);
  }

  Future<PaymentModel> confirmPayment({
    required String reference,
    required String otp,
  }) async {
    final response = await _apiClient.dio.post(
      '/payments/confirm',
      data: {
        'reference': reference,
        'otp': otp,
      },
    );
    final data = ApiResponseParser.readMap(response.data);
    return PaymentModel.fromJson(data);
  }

  Future<PaymentModel> getReceipt(String appointmentId) async {
    final response = await _apiClient.dio.get(
      '/payments/$appointmentId/receipt',
    );
    final data = ApiResponseParser.readMap(response.data);
    return PaymentModel.fromJson(data);
  }

  Future<List<PaymentModel>> getMyPayments() async {
    final response = await _apiClient.dio.get('/payments/my');
    final list = ApiResponseParser.readList(response.data);
    final result = <PaymentModel>[];

    for (final item in list) {
      if (item is Map<String, dynamic>) {
        result.add(PaymentModel.fromJson(item));
      }
    }

    return result;
  }

  Future<Uint8List> downloadReceiptPdf(String appointmentId) async {
    final response = await _apiClient.dio.get<List<int>>(
      '/payments/$appointmentId/receipt/pdf',
      options: Options(responseType: ResponseType.bytes),
    );

    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw ApiException('Receipt PDF is empty.');
    }

    return Uint8List.fromList(bytes);
  }
}

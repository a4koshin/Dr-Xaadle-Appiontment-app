import '../models/payment_model.dart';
import 'api_client.dart';
import 'api_response_parser.dart';

/// Payment API calls.
class PaymentService {
  PaymentService({required ApiClient apiClient}) : _apiClient = apiClient;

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
}

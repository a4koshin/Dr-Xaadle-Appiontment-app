import '../../core/network/apiClient.dart';
import '../../core/network/apiEndpoints.dart';

class PaymentRepository {
  Future<Map<String, dynamic>> initiatePayment({
    required String appointmentId,
    required String method,
    required String phone,
  }) async {
    final response = await ApiClient.dio.post(
      ApiEndpoints.initiatePayment,
      data: {
        'appointmentId': appointmentId,
        'method': method,
        'phone': phone,
      },
    );
    return response.data;
  }

  Future<Map<String, dynamic>> confirmPayment({
    required String reference,
    required String otp,
  }) async {
    final response = await ApiClient.dio.post(
      ApiEndpoints.confirmPayment,
      data: {
        'reference': reference,
        'otp': otp,
      },
    );
    return response.data;
  }

  Future<Map<String, dynamic>> getReceipt(String appointmentId) async {
    final response = await ApiClient.dio.get(
      ApiEndpoints.paymentReceipt(appointmentId),
    );
    return response.data;
  }
}
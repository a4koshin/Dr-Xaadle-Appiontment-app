import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/enums/payment_status.dart';
import '../models/payment_model.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'api_response_parser.dart';

/// Snapshot returned by `GET /payments/:reference/status`.
class PaymentStatusSnapshot {
  const PaymentStatusSnapshot({
    required this.reference,
    required this.appointmentId,
    required this.status,
    required this.amount,
    this.transactionId,
    this.paidAt,
    this.appointmentStatus,
  });

  final String reference;
  final String appointmentId;
  final PaymentStatus status;
  final double amount;
  final String? transactionId;
  final DateTime? paidAt;
  final String? appointmentStatus;

  factory PaymentStatusSnapshot.fromJson(Map<String, dynamic> json) {
    return PaymentStatusSnapshot(
      reference: json['reference'] as String,
      appointmentId: json['appointmentId'] as String,
      status: PaymentStatus.fromString(json['status'] as String),
      amount: (json['amount'] is num)
          ? (json['amount'] as num).toDouble()
          : double.tryParse('${json['amount']}') ?? 0,
      transactionId: json['transactionId'] as String?,
      paidAt: json['paidAt'] == null
          ? null
          : DateTime.tryParse(json['paidAt'] as String),
      appointmentStatus: json['appointmentStatus'] as String?,
    );
  }
}

/// Payment API calls — EVC Plus uses USSD PIN on phone, never in-app OTP.
class PaymentService {
  PaymentService({required this._apiClient});

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> initiatePayment({
    required String appointmentId,
    required String method,
    required String phone,
  }) async {
    // Waafi API_PURCHASE blocks until the customer finishes EVC USSD (often >20s).
    final response = await _apiClient.dio.post(
      '/payments/initiate',
      data: {'appointmentId': appointmentId, 'method': method, 'phone': phone},
      options: Options(
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 150),
      ),
    );
    return ApiResponseParser.readMap(response.data);
  }

  Future<PaymentStatusSnapshot> getPaymentStatus(String reference) async {
    final response = await _apiClient.dio.get('/payments/$reference/status');
    final data = ApiResponseParser.readMap(response.data);
    return PaymentStatusSnapshot.fromJson(data);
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

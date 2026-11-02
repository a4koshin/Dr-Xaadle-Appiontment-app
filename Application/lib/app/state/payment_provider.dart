import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/payment_model.dart';
import '../services/payment_service.dart';
import 'provider_error_helper.dart';

/// Holds payment status, method, OTP flow, and history state.
class PaymentProvider extends ChangeNotifier {
  PaymentProvider({required this.paymentService});

  final PaymentService paymentService;

  PaymentModel? currentPayment;
  Map<String, dynamic>? initiateResult;

  String selectedMethod = 'EVC_PLUS';
  String paymentPhone = '';
  String paymentReference = '';
  String paymentOtp = '';

  bool isLoading = false;
  String? errorMessage;

  List<PaymentModel> payments = [];
  bool isLoadingPayments = false;
  Uint8List? receiptPdfBytes;
  bool isDownloadingReceipt = false;

  void setSelectedMethod(String method) {
    selectedMethod = method;
    notifyListeners();
  }

  void setPaymentPhone(String phone) {
    paymentPhone = phone;
    notifyListeners();
  }

  void setPaymentOtp(String otp) {
    paymentOtp = otp;
    notifyListeners();
  }

  void clearPaymentFlow() {
    currentPayment = null;
    initiateResult = null;
    paymentReference = '';
    paymentOtp = '';
    errorMessage = null;
    notifyListeners();
  }

  Future<bool> initiatePayment({required String appointmentId}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      initiateResult = await paymentService.initiatePayment(
        appointmentId: appointmentId,
        method: selectedMethod,
        phone: paymentPhone,
      );

      final reference = initiateResult!['reference'];
      if (reference is String) {
        paymentReference = reference;
      }

      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  /// Starts payment and completes confirmation without an in-app OTP screen.
  /// EVC Plus confirms via USSD PIN on the patient's phone; mock backends
  /// accept any OTP of length ≥ 4 so we finalize silently after initiate.
  Future<bool> payWithoutOtpScreen({required String appointmentId}) async {
    final initiated = await initiatePayment(appointmentId: appointmentId);
    if (!initiated || paymentReference.isEmpty) {
      return false;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      paymentOtp = '000000';
      currentPayment = await paymentService.confirmPayment(
        reference: paymentReference,
        otp: paymentOtp,
      );
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> confirmPayment() async {
    if (paymentReference.isEmpty || paymentOtp.isEmpty) {
      errorMessage = 'Please enter the OTP.';
      notifyListeners();
      return false;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      currentPayment = await paymentService.confirmPayment(
        reference: paymentReference,
        otp: paymentOtp,
      );
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> loadReceipt(String appointmentId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      currentPayment = await paymentService.getReceipt(appointmentId);
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> loadMyPayments() async {
    isLoadingPayments = true;
    errorMessage = null;
    notifyListeners();

    try {
      payments = await paymentService.getMyPayments();
      isLoadingPayments = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoadingPayments = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> downloadReceiptPdf(String appointmentId) async {
    isDownloadingReceipt = true;
    errorMessage = null;
    notifyListeners();

    try {
      receiptPdfBytes = await paymentService.downloadReceiptPdf(appointmentId);
      isDownloadingReceipt = false;
      notifyListeners();
      return true;
    } catch (error) {
      isDownloadingReceipt = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }
}

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/enums/payment_status.dart';
import '../models/payment_model.dart';
import '../services/payment_service.dart';
import 'provider_error_helper.dart';

enum EvcPaymentPhase {
  idle,
  initiating,
  awaitingUssd,
  success,
  failed,
  timedOut,
}

/// Holds payment status, EVC USSD wait state, and history.
class PaymentProvider extends ChangeNotifier {
  PaymentProvider({
    required this.paymentService,
    this.pollInterval = const Duration(seconds: 2),
    this.pollTimeout = const Duration(seconds: 90),
  });

  final PaymentService paymentService;
  final Duration pollInterval;
  final Duration pollTimeout;

  PaymentModel? currentPayment;
  Map<String, dynamic>? initiateResult;
  PaymentStatusSnapshot? latestStatus;

  String selectedMethod = 'EVC_PLUS';
  String paymentPhone = '';
  String paymentReference = '';

  EvcPaymentPhase phase = EvcPaymentPhase.idle;
  bool isLoading = false;
  String? errorMessage;
  String? statusMessage;

  List<PaymentModel> payments = [];
  bool isLoadingPayments = false;
  Uint8List? receiptPdfBytes;
  bool isDownloadingReceipt = false;

  bool _pollCancelled = false;

  bool get isAwaitingUssd => phase == EvcPaymentPhase.awaitingUssd;
  bool get canStartNewPayment =>
      phase == EvcPaymentPhase.idle ||
      phase == EvcPaymentPhase.failed ||
      phase == EvcPaymentPhase.timedOut;

  void setSelectedMethod(String method) {
    selectedMethod = method;
    notifyListeners();
  }

  void setPaymentPhone(String phone) {
    paymentPhone = phone;
    notifyListeners();
  }

  void clearPaymentFlow() {
    _pollCancelled = true;
    currentPayment = null;
    initiateResult = null;
    latestStatus = null;
    paymentReference = '';
    errorMessage = null;
    statusMessage = null;
    phase = EvcPaymentPhase.idle;
    isLoading = false;
    notifyListeners();
  }

  /// Patient leaves the waiting screen without starting another charge.
  void abandonWaitingWithoutRetry() {
    _pollCancelled = true;
    if (phase == EvcPaymentPhase.awaitingUssd ||
        phase == EvcPaymentPhase.initiating) {
      phase = EvcPaymentPhase.idle;
      isLoading = false;
      statusMessage =
          'Payment may still be processing. Check your appointment before paying again.';
      notifyListeners();
    }
  }

  Future<bool> initiatePayment({required String appointmentId}) async {
    isLoading = true;
    errorMessage = null;
    statusMessage =
        'Approve the Hormuud USSD prompt on your phone with your EVC Plus PIN.';
    // Show USSD instructions while the backend waits on Waafi API_PURCHASE.
    phase = EvcPaymentPhase.awaitingUssd;
    notifyListeners();

    try {
      initiateResult = await paymentService.initiatePayment(
        appointmentId: appointmentId,
        method: selectedMethod,
        phone: paymentPhone,
      );

      final reference = initiateResult!['reference'];
      if (reference is! String || reference.isEmpty) {
        throw StateError('Payment reference missing from server response.');
      }
      paymentReference = reference;

      final serverMessage = initiateResult!['message'];
      if (serverMessage is String && serverMessage.isNotEmpty) {
        statusMessage = serverMessage;
      }

      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      phase = EvcPaymentPhase.failed;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  /// Starts EVC Plus payment and polls until SUCCESS, FAILED, or timeout.
  /// Never submits an OTP. Does not auto-retry after uncertain outcomes.
  Future<bool> payWithEvcUssd({required String appointmentId}) async {
    if (phase == EvcPaymentPhase.initiating ||
        phase == EvcPaymentPhase.awaitingUssd) {
      errorMessage =
          'A payment is already in progress. Approve the USSD prompt on your phone.';
      notifyListeners();
      return false;
    }

    _pollCancelled = false;
    final initiated = await initiatePayment(appointmentId: appointmentId);
    if (!initiated || paymentReference.isEmpty) {
      return false;
    }

    // Sync Waafi APPROVED may already be SUCCESS when initiate returns.
    final statusRaw = initiateResult?['status'];
    if (statusRaw is String &&
        statusRaw.toUpperCase() == 'SUCCESS') {
      phase = EvcPaymentPhase.success;
      isLoading = false;
      statusMessage = 'Payment confirmed.';
      notifyListeners();
      return true;
    }

    return _pollUntilTerminal(paymentReference);
  }

  Future<bool> _pollUntilTerminal(String reference) async {
    phase = EvcPaymentPhase.awaitingUssd;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    final deadline = DateTime.now().add(pollTimeout);
    var networkFailures = 0;

    while (!_pollCancelled && DateTime.now().isBefore(deadline)) {
      try {
        final snapshot = await paymentService.getPaymentStatus(reference);
        latestStatus = snapshot;
        networkFailures = 0;

        if (snapshot.status == PaymentStatus.success) {
          phase = EvcPaymentPhase.success;
          isLoading = false;
          statusMessage = 'Payment confirmed.';
          notifyListeners();
          return true;
        }

        if (snapshot.status == PaymentStatus.failed ||
            snapshot.status == PaymentStatus.cancelled ||
            snapshot.status == PaymentStatus.expired) {
          phase = EvcPaymentPhase.failed;
          isLoading = false;
          errorMessage =
              'Payment was not approved. You can try again with a new request.';
          notifyListeners();
          return false;
        }

        // PENDING / unknown terminal — keep waiting; do not mark FAILED.
        statusMessage =
            'Waiting for Hormuud USSD approval… Enter your EVC Plus PIN on your phone.';
        notifyListeners();
      } catch (error) {
        networkFailures += 1;
        // Network blips are not definitive failure — keep polling.
        statusMessage =
            'Checking payment status… (${getProviderErrorMessage(error)})';
        notifyListeners();
        if (networkFailures >= 8) {
          phase = EvcPaymentPhase.timedOut;
          isLoading = false;
          errorMessage =
              'Could not confirm payment status. Do not pay again until you check your appointment or Hormuud SMS.';
          notifyListeners();
          return false;
        }
      }

      await Future<void>.delayed(pollInterval);
    }

    if (_pollCancelled) {
      isLoading = false;
      notifyListeners();
      return false;
    }

    // Timeout: outcome unknown — do NOT mark FAILED or auto-retry.
    phase = EvcPaymentPhase.timedOut;
    isLoading = false;
    errorMessage =
        'Still waiting for Hormuud confirmation. Do not send another payment until you verify the first one.';
    notifyListeners();
    return false;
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

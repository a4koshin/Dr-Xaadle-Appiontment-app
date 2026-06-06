import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../core/constants/appConstants.dart';
import '../data/repositories/paymentRepository.dart';
import '../data/models/paymentModel.dart';
import '../app/routes/appRoutes.dart';

class PaymentController extends GetxController {
  final PaymentRepository _repository = PaymentRepository();

  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;

  final receipt = Rxn<PaymentModel>();

  // Payment form fields
  final selectedMethod = 'EVC_PLUS'.obs;
  final paymentPhone = ''.obs;
  final paymentReference = ''.obs;
  final otp = ''.obs;
  final currentAppointmentId = ''.obs;

  void selectMethod(String method) {
    selectedMethod.value = method;
  }

  void setPaymentPhone(String phone) {
    paymentPhone.value = phone;
  }

  void setOtp(String value) {
    otp.value = value;
  }

  Future<void> initiatePayment(String appointmentId) async {
    currentAppointmentId.value = appointmentId;
    isSubmitting.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.initiatePayment(
        appointmentId: appointmentId,
        method: selectedMethod.value,
        phone: paymentPhone.value,
      );

      final data = res['data'];
      paymentReference.value = data['reference'];

      Get.snackbar(
        'OTP Sent',
        data['message'],
        snackPosition: SnackPosition.BOTTOM,
      );

      // Go to OTP screen
      Get.toNamed(AppRoutes.paymentOtp);
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> confirmPayment() async {
    isSubmitting.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.confirmPayment(
        reference: paymentReference.value,
        otp: otp.value,
      );

      final data = res['data'];

      if (data['status'] == 'SUCCESS') {
        Get.offAllNamed(
          AppRoutes.appointmentStatus,
          arguments: currentAppointmentId.value,
        );
      } else {
        errorMessage.value = 'Payment failed. Please try again.';
      }
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> fetchReceipt(String appointmentId) async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.getReceipt(appointmentId);
      receipt.value = PaymentModel.fromJson(res['data']);
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  void clearPaymentForm() {
    selectedMethod.value = 'EVC_PLUS';
    paymentPhone.value = '';
    paymentReference.value = '';
    otp.value = '';
  }

  String _parseError(dynamic e) {
    if (e is DioException &&
        (e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout)) {
      return 'Cannot reach server at ${AppConstants.baseUrl}. '
          'Run the backend with: npm run dev';
    }
    if (e is DioException) {
      return e.response?.data['message']?.toString() ?? 'Something went wrong.';
    }
    return 'Something went wrong. Please try again.';
  }
}

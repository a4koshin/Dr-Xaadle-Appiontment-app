import 'package:get/get.dart';
import '../core/network/apiClient.dart';
import '../core/network/apiEndpoints.dart';
import '../app/theme/appColors.dart';

class ReviewController extends GetxController {
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;

  Future<void> submitReview({
    required String appointmentId,
    required int rating,
    String? comment,
  }) async {
    isSubmitting.value = true;
    errorMessage.value = '';

    try {
      await ApiClient.dio.post(
        ApiEndpoints.reviews,
        data: {
          'appointmentId': appointmentId,
          'rating': rating,
          if (comment != null && comment.trim().isNotEmpty)
            'comment': comment.trim(),
        },
      );

      Get.snackbar(
        'Thank you!',
        'Thank you for your feedback!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.primary,
        colorText: AppColors.white,
        duration: const Duration(seconds: 3),
      );

      Get.back();
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  String _parseError(dynamic e) {
    try {
      return e.response?.data['message'] ?? 'Something went wrong.';
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }
}

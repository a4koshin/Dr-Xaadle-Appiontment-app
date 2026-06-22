import 'package:flutter/material.dart';

import '../services/review_service.dart';
import 'provider_error_helper.dart';

/// Holds review submission state.
class ReviewProvider extends ChangeNotifier {
  ReviewProvider({required this.reviewService});

  final ReviewService reviewService;

  bool isLoading = false;
  String? errorMessage;

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  Future<bool> submitReview({
    required String appointmentId,
    required int rating,
    String? comment,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await reviewService.submitReview(
        appointmentId: appointmentId,
        rating: rating,
        comment: comment,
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
}

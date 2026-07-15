import 'package:flutter/material.dart';

import '../models/review_model.dart';
import '../models/reported_review_model.dart';
import '../services/review_service.dart';
import 'provider_error_helper.dart';

/// Holds review submission, browsing, and reporting state.
class ReviewProvider extends ChangeNotifier {
  ReviewProvider({required this.reviewService});

  final ReviewService reviewService;

  bool isLoading = false;
  String? errorMessage;

  List<ReviewModel> reviews = [];
  List<ReportedReviewModel> reportedReviews = [];
  bool isLoadingReviews = false;
  bool isLoadingReportedReviews = false;
  bool isReporting = false;
  Set<String> reportedReviewIds = {};

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  Future<bool> loadReviews() async {
    isLoadingReviews = true;
    errorMessage = null;
    notifyListeners();

    try {
      reviews = await reviewService.getReviews();
      isLoadingReviews = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoadingReviews = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> loadReportedReviews() async {
    isLoadingReportedReviews = true;
    errorMessage = null;
    notifyListeners();

    try {
      reportedReviews = await reviewService.getReportedReviews();
      isLoadingReportedReviews = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoadingReportedReviews = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> reportReview({
    required String reviewId,
    required String reason,
  }) async {
    isReporting = true;
    errorMessage = null;
    notifyListeners();

    try {
      await reviewService.reportReview(reviewId: reviewId, reason: reason);
      reportedReviewIds.add(reviewId);
      isReporting = false;
      notifyListeners();
      return true;
    } catch (error) {
      isReporting = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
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

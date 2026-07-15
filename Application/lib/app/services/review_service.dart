import '../models/review_model.dart';
import '../models/reported_review_model.dart';
import 'api_client.dart';
import 'api_response_parser.dart';

/// Review API calls.
class ReviewService {
  ReviewService({required this._apiClient});

  final ApiClient _apiClient;

  Future<ReviewModel> submitReview({
    required String appointmentId,
    required int rating,
    String? comment,
  }) async {
    final body = <String, dynamic>{
      'appointmentId': appointmentId,
      'rating': rating,
    };

    if (comment != null && comment.isNotEmpty) {
      body['comment'] = comment;
    }

    final response = await _apiClient.dio.post('/reviews/', data: body);
    final data = ApiResponseParser.readMap(response.data);
    return ReviewModel.fromJson(data);
  }

  Future<List<ReviewModel>> getReviews() async {
    final response = await _apiClient.dio.get('/reviews/');
    final list = ApiResponseParser.readList(response.data);
    final result = <ReviewModel>[];

    for (final item in list) {
      if (item is Map<String, dynamic>) {
        result.add(ReviewModel.fromJson(item));
      }
    }

    return result;
  }

  Future<void> reportReview({
    required String reviewId,
    required String reason,
  }) async {
    await _apiClient.dio.post(
      '/reviews/$reviewId/report',
      data: {'reason': reason},
    );
  }

  Future<List<ReportedReviewModel>> getReportedReviews() async {
    final response = await _apiClient.dio.get('/reviews/reported');
    final list = ApiResponseParser.readList(response.data);
    final result = <ReportedReviewModel>[];

    for (final item in list) {
      if (item is Map<String, dynamic>) {
        result.add(ReportedReviewModel.fromJson(item));
      }
    }

    return result;
  }
}

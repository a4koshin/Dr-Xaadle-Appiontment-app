import 'json_utils.dart';
import 'review_model.dart';

class ReportedReviewModel {
  const ReportedReviewModel({
    required this.reportId,
    required this.reason,
    required this.reportedAt,
    required this.review,
    this.reporterName,
  });

  final String reportId;
  final String reason;
  final DateTime reportedAt;
  final ReviewModel review;
  final String? reporterName;

  factory ReportedReviewModel.fromJson(Map<String, dynamic> json) {
    String? reporterName;
    final reporterJson = json['reportedBy'];
    if (reporterJson is Map<String, dynamic>) {
      reporterName = reporterJson['fullName'] as String?;
    }

    final reviewJson = json['review'];
    if (reviewJson is! Map<String, dynamic>) {
      throw const FormatException('Missing review in reported review payload.');
    }

    return ReportedReviewModel(
      reportId: json['reportId'] as String,
      reason: json['reason'] as String? ?? '',
      reportedAt: parseDateTime(json['reportedAt']),
      review: ReviewModel.fromJson(reviewJson),
      reporterName: reporterName,
    );
  }
}

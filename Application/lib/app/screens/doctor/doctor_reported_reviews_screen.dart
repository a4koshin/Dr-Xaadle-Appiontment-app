import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../state/review_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../patient/patient_formatters.dart';

class DoctorReportedReviewsScreen extends StatefulWidget {
  const DoctorReportedReviewsScreen({super.key});

  @override
  State<DoctorReportedReviewsScreen> createState() =>
      _DoctorReportedReviewsScreenState();
}

class _DoctorReportedReviewsScreenState extends State<DoctorReportedReviewsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReviewProvider>().loadReportedReviews();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Reported reviews')),
      body: Consumer<ReviewProvider>(
        builder: (context, provider, child) {
          if (provider.isLoadingReportedReviews &&
              provider.reportedReviews.isEmpty) {
            return const AppLoadingSpinner(message: 'Loading reports...');
          }

          final reports = provider.reportedReviews;

          return RefreshIndicator(
            onRefresh: () => provider.loadReportedReviews(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                if (provider.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AppErrorBox(message: provider.errorMessage!),
                  ),
                if (reports.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 80),
                    child: Center(
                      child: Text(
                        'No reported reviews.',
                        style: AppTextStyles.bodySmall,
                      ),
                    ),
                  )
                else
                  ...reports.map((report) {
                    final review = report.review;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                ...List.generate(
                                  5,
                                  (index) => Icon(
                                    index < review.rating
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    size: 18,
                                    color: AppColors.warning,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  review.patientName ?? 'Patient',
                                  style: AppTextStyles.label,
                                ),
                              ],
                            ),
                            if (review.comment != null &&
                                review.comment!.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(review.comment!, style: AppTextStyles.body),
                            ],
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.warningLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Report reason',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.warning,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(report.reason, style: AppTextStyles.body),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Reported ${formatShortDate(report.reportedAt)}'
                              '${report.reporterName != null ? ' by ${report.reporterName}' : ''}',
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}

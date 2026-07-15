import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../state/review_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../patient/patient_formatters.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
              padding: EdgeInsets.all(20.w),
              children: [
                if (provider.errorMessage != null)
                  Padding(
                    padding: EdgeInsets.only(bottom: 16.h),
                    child: AppErrorBox(message: provider.errorMessage!),
                  ),
                if (reports.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 80.h),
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
                      padding: EdgeInsets.only(bottom: 12.h),
                      child: Container(
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12.r),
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
                                    size: 18.sp,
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
                              SizedBox(height: 10.h),
                              Text(review.comment!, style: AppTextStyles.body),
                            ],
                            SizedBox(height: 12.h),
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(12.w),
                              decoration: BoxDecoration(
                                color: AppColors.warningLight,
                                borderRadius: BorderRadius.circular(8.r),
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
                                  SizedBox(height: 4.h),
                                  Text(report.reason, style: AppTextStyles.body),
                                ],
                              ),
                            ),
                            SizedBox(height: 8.h),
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

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/review_model.dart';
import '../../state/doctor_provider.dart';
import '../../state/review_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../widgets/app_text_field.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

enum _RatingFilter { all, five, four, three }

class ReviewsListScreen extends StatefulWidget {
  const ReviewsListScreen({super.key});

  @override
  State<ReviewsListScreen> createState() => _ReviewsListScreenState();
}

class _ReviewsListScreenState extends State<ReviewsListScreen> {
  _RatingFilter _filter = _RatingFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReviewProvider>().loadReviews();
      context.read<DoctorProvider>().loadProfile();
    });
  }

  List<ReviewModel> _applyFilter(List<ReviewModel> reviews) {
    switch (_filter) {
      case _RatingFilter.all:
        return reviews;
      case _RatingFilter.five:
        return reviews.where((r) => r.rating == 5).toList();
      case _RatingFilter.four:
        return reviews.where((r) => r.rating == 4).toList();
      case _RatingFilter.three:
        return reviews.where((r) => r.rating == 3).toList();
    }
  }

  Future<void> _confirmReport(String reviewId) async {
    final reason = await showDialog<String>(
      context: context,
      barrierColor: AppColors.overlay,
      builder: (_) => const _ReportReviewDialog(),
    );

    if (reason == null || reason.isEmpty || !mounted) {
      return;
    }

    final provider = context.read<ReviewProvider>();
    final success = await provider.reportReview(
      reviewId: reviewId,
      reason: reason,
    );

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Review reported. Thank you for letting us know.'
              : provider.errorMessage ?? 'Could not report this review.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Reviews')),
      body: RefreshIndicator(
        onRefresh: () => context.read<ReviewProvider>().loadReviews(),
        child: Consumer2<ReviewProvider, DoctorProvider>(
          builder: (context, reviewProvider, doctorProvider, child) {
            if (reviewProvider.isLoadingReviews && reviewProvider.reviews.isEmpty) {
              return const AppLoadingSpinner(message: 'Loading reviews...');
            }

            final filtered = _applyFilter(reviewProvider.reviews);
            final avgRating =
                doctorProvider.doctorUser?.doctorProfile?.rating ?? 0.0;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
              children: [
                _RatingSummaryHeader(
                  rating: avgRating,
                  totalReviews: reviewProvider.reviews.length,
                ),
                SizedBox(height: 16.h),
                _FilterChips(
                  selected: _filter,
                  onChanged: (filter) {
                    setState(() {
                      _filter = filter;
                    });
                  },
                ),
                SizedBox(height: 16.h),
                if (reviewProvider.errorMessage != null)
                  Padding(
                    padding: EdgeInsets.only(bottom: 16.h),
                    child: AppErrorBox(message: reviewProvider.errorMessage!),
                  ),
                if (filtered.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 60.h),
                    child: Center(
                      child: Text(
                        'No reviews yet.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  )
                else
                  ...filtered.map(
                    (review) => _ReviewCard(
                      review: review,
                      isReported: reviewProvider.reportedReviewIds.contains(
                        review.id,
                      ),
                      onReport: () => _confirmReport(review.id),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RatingSummaryHeader extends StatelessWidget {
  const _RatingSummaryHeader({
    required this.rating,
    required this.totalReviews,
  });

  final double rating;
  final int totalReviews;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            rating.toStringAsFixed(1),
            style: AppTextStyles.heading1.copyWith(color: AppColors.secondary),
          ),
          SizedBox(height: 6.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final starIndex = index + 1;
              return Icon(
                starIndex <= rating.round()
                    ? AppIconly.starBold
                    : AppIconly.star,
                color: AppColors.warning,
                size: 20.sp,
              );
            }),
          ),
          SizedBox(height: 6.h),
          Text(
            '$totalReviews review${totalReviews == 1 ? '' : 's'}',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.selected, required this.onChanged});

  final _RatingFilter selected;
  final ValueChanged<_RatingFilter> onChanged;

  static const _options = [
    (_RatingFilter.all, 'All'),
    (_RatingFilter.five, '5 Star'),
    (_RatingFilter.four, '4 Star'),
    (_RatingFilter.three, '3 Star'),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _options.length,
        separatorBuilder: (context, index) => SizedBox(width: 8.w),
        itemBuilder: (context, index) {
          final (filter, label) = _options[index];
          final isSelected = filter == selected;

          return GestureDetector(
            onTap: () => onChanged(filter),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.fieldFill,
                borderRadius: BorderRadius.circular(18.r),
              ),
              child: Text(
                label,
                style: AppTextStyles.label.copyWith(
                  fontSize: 13.sp,
                  color: isSelected
                      ? AppColors.textOnPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.review,
    required this.isReported,
    required this.onReport,
  });

  final ReviewModel review;
  final bool isReported;
  final VoidCallback onReport;

  String get _reviewerName {
    final name = review.patientName?.trim();
    if (name == null || name.isEmpty) {
      return 'Anonymous';
    }

    final parts = name.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first;
    }
    return '${parts.first} ${parts.last[0].toUpperCase()}.';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(_reviewerName, style: AppTextStyles.label),
              ),
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: AppColors.textMuted,
                  size: 20.sp,
                ),
                onSelected: (_) => onReport(),
                enabled: !isReported,
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'report',
                    child: Text('Report review'),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Row(
            children: List.generate(5, (index) {
              final starIndex = index + 1;
              return Icon(
                starIndex <= review.rating
                    ? AppIconly.starBold
                    : AppIconly.star,
                color: AppColors.warning,
                size: 16.sp,
              );
            }),
          ),
          if (review.comment != null && review.comment!.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Text(review.comment!, style: AppTextStyles.bodySmall),
          ],
          if (isReported) ...[
            SizedBox(height: 10.h),
            Text(
              'You reported this review',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReportReviewDialog extends StatefulWidget {
  const _ReportReviewDialog();

  @override
  State<_ReportReviewDialog> createState() => _ReportReviewDialogState();
}

class _ReportReviewDialogState extends State<_ReportReviewDialog> {
  final _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _controller.text.trim();
    if (reason.length < 3) {
      setState(() {
        _errorText = 'Please describe the issue (at least 3 characters).';
      });
      return;
    }
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      title: Text(
        'Report review',
        style: AppTextStyles.heading4.copyWith(color: AppColors.secondary),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tell us why this review should be reviewed by our team.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            controller: _controller,
            label: 'Reason',
            hint: 'e.g. Offensive language',
            maxLines: 3,
            errorText: _errorText,
            textInputAction: TextInputAction.done,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: AppTextStyles.label.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(
            'Report',
            style: AppTextStyles.label.copyWith(color: AppColors.error),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_fonts.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/reported_review_model.dart';
import '../../models/review_model.dart';
import '../../state/review_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../widgets/app_text_field.dart';
import '../patient/patient_formatters.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

enum _ReviewsTab { reported, all }

class DoctorReportedReviewsScreen extends StatefulWidget {
  const DoctorReportedReviewsScreen({super.key});

  @override
  State<DoctorReportedReviewsScreen> createState() =>
      _DoctorReportedReviewsScreenState();
}

class _DoctorReportedReviewsScreenState
    extends State<DoctorReportedReviewsScreen> {
  _ReviewsTab _tab = _ReviewsTab.reported;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAll();
    });
  }

  Future<void> _loadAll() async {
    final provider = context.read<ReviewProvider>();
    await Future.wait([
      provider.loadReportedReviews(),
      provider.loadReviews(),
    ]);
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

    if (success) {
      await provider.loadReportedReviews();
    }

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Review reported successfully.'
              : provider.errorMessage ?? 'Could not report this review.',
        ),
      ),
    );

    if (success) {
      setState(() => _tab = _ReviewsTab.reported);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _PageHeader(),
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 12.h),
              child: Text(
                'Review patient feedback and flag anything inappropriate.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Consumer<ReviewProvider>(
                builder: (context, provider, child) {
                  return _TabBar(
                    selected: _tab,
                    reportedCount: provider.reportedReviews.length,
                    allCount: provider.reviews.length,
                    onChanged: (tab) => setState(() => _tab = tab),
                  );
                },
              ),
            ),
            SizedBox(height: 12.h),
            Expanded(
              child: Consumer<ReviewProvider>(
                builder: (context, provider, child) {
                  final isLoading = _tab == _ReviewsTab.reported
                      ? provider.isLoadingReportedReviews &&
                          provider.reportedReviews.isEmpty
                      : provider.isLoadingReviews && provider.reviews.isEmpty;

                  if (isLoading) {
                    return const AppLoadingSpinner(
                      message: 'Loading reviews...',
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: _loadAll,
                    child: _tab == _ReviewsTab.reported
                        ? _ReportedList(
                            reports: provider.reportedReviews,
                            errorMessage: provider.errorMessage,
                          )
                        : _AllReviewsList(
                            reviews: provider.reviews,
                            reportedIds: {
                              ...provider.reportedReviewIds,
                              ...provider.reportedReviews
                                  .map((r) => r.review.id),
                            },
                            errorMessage: provider.errorMessage,
                            onReport: _confirmReport,
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 8.h),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12.r),
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(12.r),
                child: SizedBox(
                  width: 40.w,
                  height: 40.h,
                  child: Icon(
                    AppIconly.arrowBack,
                    color: AppColors.secondary,
                    size: 20.sp,
                  ),
                ),
              ),
            ),
          ),
          Text(
            'Reviews',
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontSize: 17.sp,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.selected,
    required this.reportedCount,
    required this.allCount,
    required this.onChanged,
  });

  final _ReviewsTab selected;
  final int reportedCount;
  final int allCount;
  final ValueChanged<_ReviewsTab> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabChip(
              label: 'Reported ($reportedCount)',
              isSelected: selected == _ReviewsTab.reported,
              onTap: () => onChanged(_ReviewsTab.reported),
            ),
          ),
          Expanded(
            child: _TabChip(
              label: 'All reviews ($allCount)',
              isSelected: selected == _ReviewsTab.all,
              onTap: () => onChanged(_ReviewsTab.all),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(10.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 10.h),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyles.label.copyWith(
              fontSize: 13.sp,
              color: isSelected
                  ? AppColors.textOnPrimary
                  : AppColors.textSecondary,
              fontWeight: isSelected ? AppFonts.medium : AppFonts.light,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReportedList extends StatelessWidget {
  const _ReportedList({
    required this.reports,
    this.errorMessage,
  });

  final List<ReportedReviewModel> reports;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 32.h),
      children: [
        if (errorMessage != null)
          Padding(
            padding: EdgeInsets.only(bottom: 16.h),
            child: AppErrorBox(message: errorMessage!),
          ),
        if (reports.isEmpty)
          const _EmptyState(
            icon: Icons.flag_outlined,
            title: 'No reported reviews',
            subtitle:
                'When you or a patient flags feedback, it will show up here.',
          )
        else
          ...reports.map((report) => _ReportedCard(report: report)),
      ],
    );
  }
}

class _AllReviewsList extends StatelessWidget {
  const _AllReviewsList({
    required this.reviews,
    required this.reportedIds,
    required this.onReport,
    this.errorMessage,
  });

  final List<ReviewModel> reviews;
  final Set<String> reportedIds;
  final ValueChanged<String> onReport;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 32.h),
      children: [
        if (errorMessage != null)
          Padding(
            padding: EdgeInsets.only(bottom: 16.h),
            child: AppErrorBox(message: errorMessage!),
          ),
        if (reviews.isEmpty)
          const _EmptyState(
            icon: Icons.star_outline_rounded,
            title: 'No reviews yet',
            subtitle: 'Patient feedback will appear here after completed visits.',
          )
        else
          ...reviews.map((review) {
            final isReported = reportedIds.contains(review.id);
            return _ReviewManageCard(
              review: review,
              isReported: isReported,
              onReport: isReported ? null : () => onReport(review.id),
            );
          }),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 72.h, horizontal: 12.w),
      child: Column(
        children: [
          Container(
            width: 64.w,
            height: 64.w,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Icon(icon, color: AppColors.primary, size: 28.sp),
          ),
          SizedBox(height: 16.h),
          Text(
            title,
            style: AppTextStyles.bodyLarge.copyWith(
              color: AppColors.secondary,
              fontWeight: AppFonts.medium,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMuted,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportedCard extends StatelessWidget {
  const _ReportedCard({required this.report});

  final ReportedReviewModel report;

  @override
  Widget build(BuildContext context) {
    final review = report.review;

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.patientName ?? 'Patient',
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.warningLight,
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  'Flagged',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.warning,
                    fontWeight: AppFonts.medium,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Row(
            children: List.generate(5, (index) {
              return Icon(
                index < review.rating
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                size: 16.sp,
                color: AppColors.warning,
              );
            }),
          ),
          if (review.comment != null && review.comment!.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Text(
              review.comment!,
              style: AppTextStyles.body.copyWith(height: 1.4),
            ),
          ],
          SizedBox(height: 12.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: AppColors.errorLight.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Report reason',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.error,
                    fontWeight: AppFonts.medium,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(report.reason, style: AppTextStyles.body),
              ],
            ),
          ),
          SizedBox(height: 10.h),
          Text(
            'Reported ${formatShortDate(report.reportedAt)}'
            '${report.reporterName != null ? ' by ${report.reporterName}' : ''}',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewManageCard extends StatelessWidget {
  const _ReviewManageCard({
    required this.review,
    required this.isReported,
    this.onReport,
  });

  final ReviewModel review;
  final bool isReported;
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.patientName ?? 'Patient',
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
              ),
              if (onReport != null)
                IconButton(
                  onPressed: onReport,
                  tooltip: 'Report review',
                  icon: Icon(
                    Icons.flag_outlined,
                    color: AppColors.textMuted,
                    size: 20.sp,
                  ),
                )
              else if (isReported)
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    'Reported',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.warning,
                      fontWeight: AppFonts.medium,
                    ),
                  ),
                ),
            ],
          ),
          Row(
            children: List.generate(5, (index) {
              return Icon(
                index < review.rating
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                size: 16.sp,
                color: AppColors.warning,
              );
            }),
          ),
          if (review.comment != null && review.comment!.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Text(
              review.comment!,
              style: AppTextStyles.body.copyWith(height: 1.4),
            ),
          ],
          if (review.createdAt != null) ...[
            SizedBox(height: 10.h),
            Text(
              formatShortDate(review.createdAt!),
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
            'Explain why this review should be flagged.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            controller: _controller,
            label: 'Reason',
            hint: 'e.g. Abusive or false statement',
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

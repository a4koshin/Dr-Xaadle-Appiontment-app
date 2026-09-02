import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_fonts.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/doctor_report_model.dart';

class DoctorReportsComparisonSection extends StatelessWidget {
  const DoctorReportsComparisonSection({
    super.key,
    required this.comparison,
  });

  final DoctorReportComparison comparison;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, DoctorReportMetricChange?)>[
      ('Revenue', comparison.changes['revenue']),
      ('Patients', comparison.changes['patients']),
      ('Consultations', comparison.changes['consultations']),
      ('Completed', comparison.changes['completed']),
      ('Cancelled', comparison.changes['cancelled']),
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'vs Previous month',
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontWeight: AppFonts.light,
              fontSize: 16.sp,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Percentage change from the prior calendar month',
            style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
          ),
          SizedBox(height: 12.h),
          for (final row in rows)
            if (row.$2 != null) _ComparisonRow(label: row.$1, change: row.$2!),
        ],
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({required this.label, required this.change});

  final String label;
  final DoctorReportMetricChange change;

  @override
  Widget build(BuildContext context) {
    final text = formatReportPercentChange(change.percentChange);
    final isUp = (change.percentChange ?? 0) > 0;
    final isDown = (change.percentChange ?? 0) < 0;
    final color = !change.hasPreviousData
        ? AppColors.textMuted
        : isUp
            ? AppColors.success
            : isDown
                ? AppColors.error
                : AppColors.textSecondary;

    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.body.copyWith(color: AppColors.secondary),
            ),
          ),
          Text(
            text,
            style: AppTextStyles.label.copyWith(color: color, fontSize: 13.sp),
          ),
        ],
      ),
    );
  }
}

class DoctorReportsYearlyBreakdownSection extends StatelessWidget {
  const DoctorReportsYearlyBreakdownSection({
    super.key,
    required this.breakdown,
  });

  final DoctorReportYearlyBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${breakdown.year} breakdown',
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontWeight: AppFonts.light,
              fontSize: 16.sp,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'January through December',
            style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
          ),
          SizedBox(height: 12.h),
          for (final month in breakdown.months) ...[
            _MonthRow(month: month),
            if (month.month < 12)
              Divider(height: 20.h, color: AppColors.border),
          ],
        ],
      ),
    );
  }
}

class _MonthRow extends StatelessWidget {
  const _MonthRow({required this.month});

  final DoctorReportYearMonthRow month;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          month.label,
          style: AppTextStyles.label.copyWith(
            color: AppColors.secondary,
            fontSize: 14.sp,
          ),
        ),
        SizedBox(height: 6.h),
        Wrap(
          spacing: 10.w,
          runSpacing: 6.h,
          children: [
            _chip('Patients', '${month.patients}'),
            _chip('Consults', '${month.consultations}'),
            _chip('Revenue', _formatUsd(month.revenue)),
            _chip('Completed', '${month.completed}'),
            _chip('Cancelled', '${month.cancelled}'),
            _chip('Audio', '${month.audioCalls}'),
            _chip('Video', '${month.videoCalls}'),
          ],
        ),
      ],
    );
  }

  String _formatUsd(double amount) {
    if (amount == amount.roundToDouble()) {
      return '\$${amount.toStringAsFixed(0)}';
    }
    return '\$${amount.toStringAsFixed(2)}';
  }

  Widget _chip(String label, String value) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Text(
        '$label $value',
        style: AppTextStyles.caption.copyWith(
          color: AppColors.textSecondary,
          fontSize: 11.sp,
        ),
      ),
    );
  }
}

class DoctorReportsExportBar extends StatelessWidget {
  const DoctorReportsExportBar({
    super.key,
    required this.isExporting,
    required this.onExportPdf,
    required this.onExportCsv,
  });

  final bool isExporting;
  final VoidCallback onExportPdf;
  final VoidCallback onExportCsv;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Export',
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontWeight: AppFonts.light,
              fontSize: 16.sp,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Uses the same report data as this dashboard',
            style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isExporting ? null : onExportPdf,
                  icon: Icon(Icons.picture_as_pdf_outlined, size: 18.sp),
                  label: Text(
                    'PDF',
                    style: AppTextStyles.label.copyWith(fontSize: 13.sp),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isExporting ? null : onExportCsv,
                  icon: Icon(Icons.table_rows_outlined, size: 18.sp),
                  label: Text(
                    'CSV',
                    style: AppTextStyles.label.copyWith(fontSize: 13.sp),
                  ),
                ),
              ),
            ],
          ),
          if (isExporting) ...[
            SizedBox(height: 10.h),
            const LinearProgressIndicator(color: AppColors.primary),
          ],
        ],
      ),
    );
  }
}

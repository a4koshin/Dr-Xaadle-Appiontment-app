import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_fonts.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/doctor_earnings_model.dart';
import '../../state/doctor_earnings_provider.dart';
import '../../widgets/app_error_dialog.dart';
import '../../widgets/app_loading_spinner.dart';
import '../patient/patient_formatters.dart';
import '../patient/widgets/doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class DoctorEarningsScreen extends StatefulWidget {
  const DoctorEarningsScreen({super.key});

  @override
  State<DoctorEarningsScreen> createState() => _DoctorEarningsScreenState();
}

class _DoctorEarningsScreenState extends State<DoctorEarningsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData([DoctorEarningsPeriod? period]) async {
    final provider = context.read<DoctorEarningsProvider>();
    await provider.loadEarnings(period);
    if (!mounted) {
      return;
    }
    final action = await AppErrorDialog.presentLoadError(
      context,
      message: provider.errorMessage,
      clearError: provider.clearError,
    );
    if (!mounted) {
      return;
    }
    if (action == AppErrorDialogAction.retry) {
      await _loadData(period);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Earnings'),
      ),
      body: Consumer<DoctorEarningsProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.earnings == null) {
            return const AppLoadingSpinner(message: 'Loading earnings...');
          }

          final earnings = provider.earnings;
          final total = earnings?.totalEarnings ?? 0;
          final count = earnings?.appointmentCount ?? 0;
          final average = count == 0 ? 0.0 : total / count;

          return RefreshIndicator(
            onRefresh: _loadData,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
              children: [
                _PeriodChips(
                  selected: provider.period,
                  onSelected: (period) {
                    _loadData(period);
                  },
                ),
                SizedBox(height: 16.h),
                _EarningsHero(
                  total: total,
                  visitCount: count,
                  periodLabel: provider.period.subtitle,
                ),
                SizedBox(height: 14.h),
                _EarningsSnapshot(
                  visits: count,
                  average: average,
                  periodLabel: provider.period.label,
                ),
                Padding(
                  padding: EdgeInsets.only(top: 28.h, bottom: 8.h),
                  child: Text(
                    'PAYMENTS',
                    style: AppTextStyles.overline.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 11.sp,
                      fontWeight: AppFonts.light,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                if (earnings == null || earnings.breakdown.isEmpty)
                  const _EmptyPayments()
                else
                  ...List.generate(earnings.breakdown.length, (index) {
                    final item = earnings.breakdown[index];
                    return _PaymentRow(
                      item: item,
                      showDivider: index < earnings.breakdown.length - 1,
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

class _PeriodChips extends StatelessWidget {
  const _PeriodChips({
    required this.selected,
    required this.onSelected,
  });

  final DoctorEarningsPeriod selected;
  final ValueChanged<DoctorEarningsPeriod> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: DoctorEarningsPeriod.values.map((period) {
        final isSelected = period == selected;
        return Padding(
          padding: EdgeInsets.only(right: 8.w),
          child: Material(
            color: isSelected ? AppColors.primary : AppColors.fieldFill,
            borderRadius: BorderRadius.circular(20.r),
            child: InkWell(
              onTap: () => onSelected(period),
              borderRadius: BorderRadius.circular(20.r),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                child: Text(
                  period.label,
                  style: AppTextStyles.label.copyWith(
                    color: isSelected
                        ? AppColors.textOnPrimary
                        : AppColors.secondary,
                    fontSize: 13.sp,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _EarningsHero extends StatelessWidget {
  const _EarningsHero({
    required this.total,
    required this.visitCount,
    required this.periodLabel,
  });

  final double total;
  final int visitCount;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -28.h,
            right: -20.w,
            child: Container(
              width: 110.w,
              height: 110.h,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            bottom: -36.h,
            left: -16.w,
            child: Container(
              width: 90.w,
              height: 90.h,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(18.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32.w,
                      height: 32.h,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        AppIconly.wallet,
                        color: AppColors.primary,
                        size: 16.sp,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        'Total earned',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.heroMuted,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.heroBadge,
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        periodLabel,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.heroUpcomingBadgeText,
                          fontSize: 11.sp,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                Text(
                  formatMoney(total),
                  style: AppTextStyles.heading1.copyWith(
                    color: AppColors.textOnSecondary,
                    fontSize: 32.sp,
                    fontWeight: AppFonts.medium,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  visitCount == 1
                      ? '1 paid consultation'
                      : '$visitCount paid consultations',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.heroMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EarningsSnapshot extends StatelessWidget {
  const _EarningsSnapshot({
    required this.visits,
    required this.average,
    required this.periodLabel,
  });

  final int visits;
  final double average;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 16.h),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _SnapshotItem(value: '$visits', label: 'Visits'),
            ),
            VerticalDivider(width: 1.w, thickness: 1, color: AppColors.border),
            Expanded(
              child: _SnapshotItem(
                value: formatMoney(average),
                label: 'Average',
                emphasize: true,
              ),
            ),
            VerticalDivider(width: 1.w, thickness: 1, color: AppColors.border),
            Expanded(
              child: _SnapshotItem(value: periodLabel, label: 'Period'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SnapshotItem extends StatelessWidget {
  const _SnapshotItem({
    required this.value,
    required this.label,
    this.emphasize = false,
  });

  final String value;
  final String label;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(
            color: emphasize ? AppColors.primary : AppColors.secondary,
            fontSize: 16.sp,
            fontWeight: AppFonts.medium,
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textMuted,
            fontSize: 11.sp,
          ),
        ),
      ],
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.item,
    required this.showDivider,
  });

  final EarningsBreakdownItem item;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12.h),
          child: Row(
            children: [
              DoctorAvatar(
                name: item.patientName,
                imageUrl: item.patientAvatarUrl,
                size: 44.sp,
                backgroundColor: AppColors.primary,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.patientName,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.secondary,
                        fontSize: 15.sp,
                        fontWeight: AppFonts.light,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      formatShortDate(item.date),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 12.sp,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                formatMoney(item.amount),
                style: AppTextStyles.label.copyWith(
                  color: AppColors.primary,
                  fontSize: 14.sp,
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          Divider(
            height: 1.h,
            indent: 56.w,
            color: AppColors.border,
          ),
      ],
    );
  }
}

class _EmptyPayments extends StatelessWidget {
  const _EmptyPayments();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 28.h),
      child: Column(
        children: [
          Container(
            width: 48.w,
            height: 48.h,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Icon(
              AppIconly.wallet,
              color: AppColors.primary,
              size: 22.sp,
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            'No payments yet',
            style: AppTextStyles.label.copyWith(
              color: AppColors.secondary,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Paid consultations will show up here.',
            style: AppTextStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

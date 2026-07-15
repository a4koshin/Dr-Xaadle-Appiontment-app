import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/doctor_earnings_model.dart';
import '../../state/doctor_earnings_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../patient/patient_formatters.dart';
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
      context.read<DoctorEarningsProvider>().loadEarnings();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Earnings')),
      body: Consumer<DoctorEarningsProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.earnings == null) {
            return const AppLoadingSpinner(message: 'Loading earnings...');
          }

          final earnings = provider.earnings;

          return RefreshIndicator(
            onRefresh: () => provider.loadEarnings(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(20.w),
              children: [
                if (provider.errorMessage != null)
                  Padding(
                    padding: EdgeInsets.only(bottom: 16.h),
                    child: AppErrorBox(message: provider.errorMessage!),
                  ),
                SegmentedButton<DoctorEarningsPeriod>(
                  segments: DoctorEarningsPeriod.values
                      .map(
                        (period) => ButtonSegment(
                          value: period,
                          label: Text(period.label),
                        ),
                      )
                      .toList(),
                  selected: {provider.period},
                  onSelectionChanged: (selection) {
                    provider.loadEarnings(selection.first);
                  },
                ),
                SizedBox(height: 20.h),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(20.w),
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            AppIconly.wallet,
                            color: AppColors.heroMuted,
                            size: 18.sp,
                          ),
                          SizedBox(width: 8.w),
                          Text(
                            'Total earned',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.heroMuted,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        formatMoney(earnings?.totalEarnings ?? 0),
                        style: AppTextStyles.heading2.copyWith(
                          color: AppColors.textOnSecondary,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        '${earnings?.appointmentCount ?? 0} paid consultation${(earnings?.appointmentCount ?? 0) == 1 ? '' : 's'}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.heroMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 28.h),
                Text('Breakdown', style: AppTextStyles.heading4),
                SizedBox(height: 12.h),
                if (earnings == null || earnings.breakdown.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(24.w),
                    decoration: BoxDecoration(
                      color: AppColors.fieldFill,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Text(
                      'No payments in this period yet.',
                      style: AppTextStyles.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  ...earnings.breakdown.map((item) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: Container(
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.patientName,
                                    style: AppTextStyles.label,
                                  ),
                                  SizedBox(height: 4.h),
                                  Text(
                                    formatShortDate(item.date),
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              formatMoney(item.amount),
                              style: AppTextStyles.label.copyWith(
                                color: AppColors.primary,
                              ),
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

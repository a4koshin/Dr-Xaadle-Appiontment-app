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
              padding: const EdgeInsets.all(20),
              children: [
                if (provider.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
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
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            AppIconly.wallet,
                            color: AppColors.heroMuted,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Total earned',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.heroMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        formatMoney(earnings?.totalEarnings ?? 0),
                        style: AppTextStyles.heading2.copyWith(
                          color: AppColors.textOnSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${earnings?.appointmentCount ?? 0} paid consultation${(earnings?.appointmentCount ?? 0) == 1 ? '' : 's'}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.heroMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text('Breakdown', style: AppTextStyles.heading4),
                const SizedBox(height: 12),
                if (earnings == null || earnings.breakdown.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.fieldFill,
                      borderRadius: BorderRadius.circular(12),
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
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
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
                                  const SizedBox(height: 4),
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

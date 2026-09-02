import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_fonts.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/doctor_report_model.dart';

class DoctorReportsAnalyticsSection extends StatelessWidget {
  const DoctorReportsAnalyticsSection({
    super.key,
    required this.analytics,
    required this.metric,
    required this.granularity,
    required this.isLoading,
    required this.errorMessage,
    required this.onMetricChanged,
    required this.onGranularityChanged,
    required this.onRetry,
  });

  final DoctorReportAnalytics? analytics;
  final DoctorReportChartMetric metric;
  final DoctorReportGranularity granularity;
  final bool isLoading;
  final String? errorMessage;
  final ValueChanged<DoctorReportChartMetric> onMetricChanged;
  final ValueChanged<DoctorReportGranularity> onGranularityChanged;
  final VoidCallback onRetry;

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
            'Analytics',
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontWeight: AppFonts.light,
            ),
          ),
          SizedBox(height: 12.h),
          _MetricToggle(selected: metric, onChanged: onMetricChanged),
          SizedBox(height: 10.h),
          _GranularityChips(
            selected: granularity,
            metric: metric,
            onChanged: onGranularityChanged,
          ),
          SizedBox(height: 16.h),
          if (errorMessage != null)
            Column(
              children: [
                Text(
                  errorMessage!,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.error,
                  ),
                ),
                SizedBox(height: 10.h),
                TextButton(
                  onPressed: onRetry,
                  child: Text(
                    'Retry',
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            )
          else if (isLoading && analytics == null)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 48.h),
              child: const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          else if (analytics == null || !_hasDataForMetric(analytics!, metric))
            _ChartEmptyState(metric: metric)
          else ...[
            SizedBox(
              height: 220.h,
              child: switch (metric) {
                DoctorReportChartMetric.revenue =>
                  _RevenueChart(series: analytics!.series),
                DoctorReportChartMetric.consultations =>
                  _ConsultationsChart(series: analytics!.series),
                DoctorReportChartMetric.patientGrowth =>
                  _PatientGrowthChart(series: analytics!.series),
              },
            ),
            if (metric == DoctorReportChartMetric.consultations) ...[
              SizedBox(height: 12.h),
              const _ConsultationsLegend(),
            ],
          ],
        ],
      ),
    );
  }
}

bool _hasDataForMetric(
  DoctorReportAnalytics analytics,
  DoctorReportChartMetric metric,
) {
  switch (metric) {
    case DoctorReportChartMetric.revenue:
      return analytics.series.any((point) => point.revenue > 0);
    case DoctorReportChartMetric.consultations:
      return analytics.series.any((point) => point.consultations.total > 0);
    case DoctorReportChartMetric.patientGrowth:
      return analytics.hasPatientGrowthData;
  }
}

class _MetricToggle extends StatelessWidget {
  const _MetricToggle({
    required this.selected,
    required this.onChanged,
  });

  final DoctorReportChartMetric selected;
  final ValueChanged<DoctorReportChartMetric> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ToggleChip(
              label: 'Revenue',
              isSelected: selected == DoctorReportChartMetric.revenue,
              onTap: () => onChanged(DoctorReportChartMetric.revenue),
            ),
          ),
          Expanded(
            child: _ToggleChip(
              label: 'Consults',
              isSelected: selected == DoctorReportChartMetric.consultations,
              onTap: () => onChanged(DoctorReportChartMetric.consultations),
            ),
          ),
          Expanded(
            child: _ToggleChip(
              label: 'Patients',
              isSelected: selected == DoctorReportChartMetric.patientGrowth,
              onTap: () => onChanged(DoctorReportChartMetric.patientGrowth),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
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
            ),
          ),
        ),
      ),
    );
  }
}

class _GranularityChips extends StatelessWidget {
  const _GranularityChips({
    required this.selected,
    required this.metric,
    required this.onChanged,
  });

  final DoctorReportGranularity selected;
  final DoctorReportChartMetric metric;
  final ValueChanged<DoctorReportGranularity> onChanged;

  @override
  Widget build(BuildContext context) {
    final options = metric == DoctorReportChartMetric.patientGrowth
        ? const [
            DoctorReportGranularity.monthly,
            DoctorReportGranularity.yearly,
          ]
        : DoctorReportGranularity.values;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((value) {
          final isSelected = value == selected;
          return Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: Material(
              color: isSelected ? AppColors.secondary : AppColors.surface,
              borderRadius: BorderRadius.circular(16.r),
              child: InkWell(
                onTap: () => onChanged(value),
                borderRadius: BorderRadius.circular(16.r),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(
                      color:
                          isSelected ? AppColors.secondary : AppColors.border,
                    ),
                  ),
                  child: Text(
                    value.label,
                    style: AppTextStyles.caption.copyWith(
                      color: isSelected
                          ? AppColors.textOnPrimary
                          : AppColors.textSecondary,
                      fontSize: 12.sp,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ChartEmptyState extends StatelessWidget {
  const _ChartEmptyState({required this.metric});

  final DoctorReportChartMetric metric;

  @override
  Widget build(BuildContext context) {
    final subtitle = switch (metric) {
      DoctorReportChartMetric.revenue =>
        'Successful payments in this period will plot here.',
      DoctorReportChartMetric.consultations =>
        'Consultation outcomes in this period will plot here.',
      DoctorReportChartMetric.patientGrowth =>
        'New patient first visits will plot here by month or year.',
    };

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 36.h),
      child: Column(
        children: [
          Icon(Icons.show_chart_rounded, color: AppColors.textMuted, size: 28.sp),
          SizedBox(height: 8.h),
          Text(
            'No chart data yet',
            style: AppTextStyles.body.copyWith(color: AppColors.secondary),
          ),
          SizedBox(height: 4.h),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _ConsultationsLegend extends StatelessWidget {
  const _ConsultationsLegend();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _LegendDot(color: AppColors.primary, label: 'Completed'),
        SizedBox(width: 12.w),
        _LegendDot(color: AppColors.statusCancelled, label: 'Cancelled'),
        SizedBox(width: 12.w),
        _LegendDot(color: AppColors.warning, label: 'Missed'),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 6.w),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

String _shortLabel(String label) {
  if (label.length <= 7) {
    return label;
  }
  // 2026-09-01 -> 09-01, 2026-09 -> 09, W weeks already short.
  final parts = label.split('-');
  if (parts.length == 3) {
    return '${parts[1]}-${parts[2]}';
  }
  if (parts.length == 2 && parts[0].length == 4) {
    return parts[1];
  }
  return label;
}

double _niceMax(double value) {
  if (value <= 0) {
    return 1;
  }
  final padded = value * 1.2;
  if (padded <= 1) {
    return 1;
  }
  return padded.ceilToDouble();
}

class _RevenueChart extends StatelessWidget {
  const _RevenueChart({required this.series});

  final List<DoctorReportSeriesPoint> series;

  @override
  Widget build(BuildContext context) {
    final maxY = _niceMax(
      series.fold<double>(0, (max, point) => point.revenue > max ? point.revenue : max),
    );

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (series.length - 1).clamp(0, 10000).toDouble(),
        minY: 0,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: AppColors.border,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              getTitlesWidget: (value, meta) {
                if (value == 0 || value == meta.max) {
                  return Text(
                    '\$${value.toInt()}',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 10.sp,
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: _labelInterval(series.length).toDouble(),
              getTitlesWidget: (value, meta) {
                final index = value.round();
                if (index < 0 || index >= series.length) {
                  return const SizedBox.shrink();
                }
                if (index % _labelInterval(series.length) != 0 &&
                    index != series.length - 1) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: EdgeInsets.only(top: 6.h),
                  child: Text(
                    _shortLabel(series[index].label),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 10.sp,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) {
              return spots.map((spot) {
                final point = series[spot.x.toInt()];
                return LineTooltipItem(
                  '${point.label}\n\$${point.revenue.toStringAsFixed(point.revenue == point.revenue.roundToDouble() ? 0 : 2)}',
                  AppTextStyles.caption.copyWith(
                    color: AppColors.textOnPrimary,
                  ),
                );
              }).toList();
            },
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < series.length; i++)
                FlSpot(i.toDouble(), series[i].revenue),
            ],
            isCurved: true,
            color: AppColors.primary,
            barWidth: 3,
            dotData: FlDotData(
              show: series.length <= 14,
            ),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.primary.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsultationsChart extends StatelessWidget {
  const _ConsultationsChart({required this.series});

  final List<DoctorReportSeriesPoint> series;

  @override
  Widget build(BuildContext context) {
    final maxY = _niceMax(
      series.fold<double>(0, (max, point) {
        final total = point.consultations.total.toDouble();
        return total > max ? total : max;
      }),
    );

    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: AppColors.border,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                if (value == 0 || value == meta.max) {
                  return Text(
                    value.toInt().toString(),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 10.sp,
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= series.length) {
                  return const SizedBox.shrink();
                }
                if (index % _labelInterval(series.length) != 0 &&
                    index != series.length - 1) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: EdgeInsets.only(top: 6.h),
                  child: Text(
                    _shortLabel(series[index].label),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 10.sp,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < series.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: series[i].consultations.total.toDouble(),
                  width: series.length > 20 ? 6 : 12,
                  borderRadius: BorderRadius.circular(4),
                  rodStackItems: [
                    BarChartRodStackItem(
                      0,
                      series[i].consultations.completed.toDouble(),
                      AppColors.primary,
                    ),
                    BarChartRodStackItem(
                      series[i].consultations.completed.toDouble(),
                      (series[i].consultations.completed +
                              series[i].consultations.cancelled)
                          .toDouble(),
                      AppColors.statusCancelled,
                    ),
                    BarChartRodStackItem(
                      (series[i].consultations.completed +
                              series[i].consultations.cancelled)
                          .toDouble(),
                      series[i].consultations.total.toDouble(),
                      AppColors.warning,
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _PatientGrowthChart extends StatelessWidget {
  const _PatientGrowthChart({required this.series});

  final List<DoctorReportSeriesPoint> series;

  @override
  Widget build(BuildContext context) {
    final maxY = _niceMax(
      series.fold<double>(
        0,
        (max, point) =>
            point.newPatients > max ? point.newPatients.toDouble() : max,
      ),
    );

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (series.length - 1).clamp(0, 10000).toDouble(),
        minY: 0,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: AppColors.border,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                if (value == 0 || value == meta.max) {
                  return Text(
                    value.toInt().toString(),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 10.sp,
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: _labelInterval(series.length).toDouble(),
              getTitlesWidget: (value, meta) {
                final index = value.round();
                if (index < 0 || index >= series.length) {
                  return const SizedBox.shrink();
                }
                if (index % _labelInterval(series.length) != 0 &&
                    index != series.length - 1) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: EdgeInsets.only(top: 6.h),
                  child: Text(
                    _shortLabel(series[index].label),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 10.sp,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) {
              return spots.map((spot) {
                final point = series[spot.x.toInt()];
                final count = point.newPatients;
                return LineTooltipItem(
                  '${point.label}\n$count new ${count == 1 ? 'patient' : 'patients'}',
                  AppTextStyles.caption.copyWith(
                    color: AppColors.textOnPrimary,
                  ),
                );
              }).toList();
            },
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < series.length; i++)
                FlSpot(i.toDouble(), series[i].newPatients.toDouble()),
            ],
            isCurved: true,
            color: AppColors.secondary,
            barWidth: 3,
            dotData: FlDotData(
              show: series.length <= 14,
            ),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.secondary.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

int _labelInterval(int count) {
  if (count <= 7) {
    return 1;
  }
  if (count <= 14) {
    return 2;
  }
  if (count <= 31) {
    return 4;
  }
  return (count / 6).ceil().clamp(1, 60);
}

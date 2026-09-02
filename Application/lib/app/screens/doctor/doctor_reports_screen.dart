import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_fonts.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/doctor_report_model.dart';
import '../../state/doctor_reports_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../patient/patient_formatters.dart';
import 'widgets/doctor_reports_analytics_section.dart';
import 'widgets/doctor_reports_period_extras.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:printing/printing.dart';

class DoctorReportsScreen extends StatefulWidget {
  const DoctorReportsScreen({super.key});

  @override
  State<DoctorReportsScreen> createState() => _DoctorReportsScreenState();
}

class _DoctorReportsScreenState extends State<DoctorReportsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DoctorReportsProvider>().loadReports();
    });
  }

  Future<void> _onPeriodSelected(DoctorReportPeriod period) async {
    final provider = context.read<DoctorReportsProvider>();
    if (period == DoctorReportPeriod.custom) {
      await _pickCustomRange();
      return;
    }
    await provider.loadReports(selectedPeriod: period);
  }

  Future<void> _pickCustomRange() async {
    final provider = context.read<DoctorReportsProvider>();
    final now = DateTime.now();
    final initialStart = provider.customRange?.start ??
        now.subtract(const Duration(days: 7));
    final initialEnd = provider.customRange?.end ?? now;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: DateTimeRange(start: initialStart, end: initialEnd),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.primary,
                  onPrimary: AppColors.textOnPrimary,
                  surface: AppColors.surface,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null || !mounted) {
      return;
    }

    await provider.loadReports(
      selectedPeriod: DoctorReportPeriod.custom,
      selectedCustomRange: DateTimeRangeLocal(
        start: picked.start,
        end: picked.end,
      ),
    );
  }

  Future<void> _exportPdf() async {
    final provider = context.read<DoctorReportsProvider>();
    final bytes = await provider.exportPdf();
    if (!mounted) {
      return;
    }
    if (bytes == null) {
      final message = provider.exportMessage ?? 'Could not export PDF.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    final range = provider.activeRange;
    final name = range == null
        ? 'dr-xaadle-report.pdf'
        : 'dr-xaadle-report-${range.startDateApi}_to_${range.endDateApi}.pdf';
    await Printing.layoutPdf(onLayout: (_) async => bytes, name: name);
  }

  Future<void> _exportCsv() async {
    final provider = context.read<DoctorReportsProvider>();
    final ok = await provider.exportCsvToClipboard();
    if (!mounted) {
      return;
    }
    final message = provider.exportMessage ??
        (ok ? 'CSV copied to clipboard.' : 'Could not export CSV.');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _ReportsHeader(),
            Expanded(
              child: Consumer<DoctorReportsProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoading && provider.report == null) {
                    return const AppLoadingSpinner(
                      message: 'Loading reports...',
                    );
                  }

                  if (provider.errorMessage != null &&
                      provider.report == null) {
                    return _ErrorState(
                      message: provider.errorMessage!,
                      onRetry: provider.retry,
                    );
                  }

                  final report =
                      provider.report ?? DoctorReportSummary.empty();

                  return RefreshIndicator(
                    onRefresh: provider.retry,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
                      children: [
                        if (provider.errorMessage != null)
                          Padding(
                            padding: EdgeInsets.only(bottom: 12.h),
                            child: AppErrorBox(
                              message: provider.errorMessage!,
                            ),
                          ),
                        _PeriodChips(
                          selected: provider.period,
                          onSelected: _onPeriodSelected,
                          onCustomTap: _pickCustomRange,
                        ),
                        if (provider.activeRange != null) ...[
                          SizedBox(height: 10.h),
                          Text(
                            _rangeLabel(provider),
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                        SizedBox(height: 16.h),
                        if (report.isEmpty)
                          const _EmptyState()
                        else ...[
                          _PatientSummarySection(report: report),
                          SizedBox(height: 16.h),
                          _AppointmentSummarySection(report: report),
                          SizedBox(height: 16.h),
                          _RevenueSummarySection(report: report),
                          SizedBox(height: 16.h),
                          _CallsSummarySection(report: report),
                          SizedBox(height: 16.h),
                          _ChatSummarySection(report: report),
                          if (provider.comparison != null) ...[
                            SizedBox(height: 16.h),
                            DoctorReportsComparisonSection(
                              comparison: provider.comparison!,
                            ),
                          ],
                          if (provider.yearlyBreakdown != null) ...[
                            SizedBox(height: 16.h),
                            DoctorReportsYearlyBreakdownSection(
                              breakdown: provider.yearlyBreakdown!,
                            ),
                          ],
                        ],
                        SizedBox(height: 20.h),
                        DoctorReportsAnalyticsSection(
                          analytics: provider.analytics,
                          metric: provider.chartMetric,
                          granularity: provider.granularity,
                          isLoading: provider.isLoadingAnalytics,
                          errorMessage: provider.analyticsErrorMessage,
                          onMetricChanged: (metric) {
                            provider.setChartMetric(metric);
                          },
                          onGranularityChanged: provider.setGranularity,
                          onRetry: () {
                            provider.retry();
                          },
                        ),
                        SizedBox(height: 16.h),
                        DoctorReportsExportBar(
                          isExporting: provider.isExporting,
                          onExportPdf: _exportPdf,
                          onExportCsv: _exportCsv,
                        ),
                      ],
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

  String _rangeLabel(DoctorReportsProvider provider) {
    final range = provider.activeRange;
    if (range == null) {
      return '';
    }
    final start = formatShortDate(range.start);
    final end = formatShortDate(range.end);
    if (start == end) {
      return start;
    }
    return '$start – $end';
  }
}

class _ReportsHeader extends StatelessWidget {
  const _ReportsHeader();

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
            'Reports',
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

class _PeriodChips extends StatelessWidget {
  const _PeriodChips({
    required this.selected,
    required this.onSelected,
    required this.onCustomTap,
  });

  final DoctorReportPeriod selected;
  final ValueChanged<DoctorReportPeriod> onSelected;
  final VoidCallback onCustomTap;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: DoctorReportPeriod.values.map((period) {
          final isSelected = period == selected;
          return Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: Material(
              color: isSelected ? AppColors.primary : AppColors.surface,
              borderRadius: BorderRadius.circular(20.r),
              child: InkWell(
                onTap: () {
                  if (period == DoctorReportPeriod.custom && isSelected) {
                    onCustomTap();
                    return;
                  }
                  onSelected(period);
                },
                borderRadius: BorderRadius.circular(20.r),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.border,
                    ),
                  ),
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
      ),
    );
  }
}

class _PatientSummarySection extends StatelessWidget {
  const _PatientSummarySection({required this.report});

  final DoctorReportSummary report;

  @override
  Widget build(BuildContext context) {
    return _SummarySection(
      title: 'Patients',
      cards: [
        _StatCardData(
          label: 'Total patients',
          value: '${report.patients.total}',
          subtitle: 'In period',
          icon: Icons.people_outline_rounded,
        ),
        _StatCardData(
          label: 'New patients',
          value: '${report.patients.newPatients}',
          subtitle: 'First visit',
          icon: Icons.person_add_alt_1_outlined,
        ),
        _StatCardData(
          label: 'Returning',
          value: '${report.patients.returningPatients}',
          subtitle: 'Seen before',
          icon: Icons.replay_rounded,
        ),
        _StatCardData(
          label: 'Unique served',
          value: '${report.patients.uniqueServed}',
          subtitle: 'No duplicates',
          icon: Icons.fingerprint_rounded,
        ),
      ],
    );
  }
}

class _AppointmentSummarySection extends StatelessWidget {
  const _AppointmentSummarySection({required this.report});

  final DoctorReportSummary report;

  @override
  Widget build(BuildContext context) {
    final a = report.consultations;
    return _SummarySection(
      title: 'Appointments',
      cards: [
        _StatCardData(
          label: 'Total',
          value: '${a.total}',
          subtitle: 'All statuses',
          icon: AppIconly.calendar,
        ),
        _StatCardData(
          label: 'Completed',
          value: '${a.completed}',
          subtitle: 'Finished visits',
          icon: Icons.check_circle_outline_rounded,
        ),
        _StatCardData(
          label: 'Pending',
          value: '${a.pending}',
          subtitle: 'Awaiting action',
          icon: Icons.hourglass_empty_rounded,
        ),
        _StatCardData(
          label: 'Cancelled',
          value: '${a.cancelled}',
          subtitle: 'Cancelled / declined',
          icon: Icons.cancel_outlined,
        ),
        _StatCardData(
          label: 'Missed',
          value: '${a.missed}',
          subtitle: 'Past approved',
          icon: Icons.event_busy_rounded,
        ),
      ],
    );
  }
}

class _RevenueSummarySection extends StatelessWidget {
  const _RevenueSummarySection({required this.report});

  final DoctorReportSummary report;

  @override
  Widget build(BuildContext context) {
    return _SummarySection(
      title: 'Revenue',
      cards: [
        _StatCardData(
          label: 'Gross Revenue',
          value: formatUsd(report.revenue.gross),
          subtitle: 'Paid in period',
          icon: AppIconly.wallet,
        ),
        _StatCardData(
          label: 'Net Revenue',
          value: formatUsd(report.revenue.net),
          subtitle: 'After refunds',
          icon: Icons.payments_outlined,
        ),
      ],
    );
  }
}

class _CallsSummarySection extends StatelessWidget {
  const _CallsSummarySection({required this.report});

  final DoctorReportSummary report;

  @override
  Widget build(BuildContext context) {
    final calls = report.calls;
    return _SummarySection(
      title: 'Calls',
      cards: [
        _StatCardData(
          label: 'Audio calls',
          value: '${calls.audio}',
          subtitle: 'Total audio',
          icon: Icons.call_outlined,
        ),
        _StatCardData(
          label: 'Video calls',
          value: '${calls.video}',
          subtitle: 'Total video',
          icon: Icons.videocam_outlined,
        ),
        _StatCardData(
          label: 'Answered',
          value: '${calls.answered}',
          subtitle: 'Connected calls',
          icon: Icons.call_end_outlined,
        ),
        _StatCardData(
          label: 'Missed',
          value: '${calls.missed}',
          subtitle: 'Unanswered',
          icon: Icons.phone_missed_outlined,
        ),
        _StatCardData(
          label: 'Rejected',
          value: '${calls.rejected}',
          subtitle: 'Declined',
          icon: Icons.phone_disabled_outlined,
        ),
        _StatCardData(
          label: 'Avg duration',
          value: formatReportDuration(calls.averageDurationSeconds),
          subtitle: 'Answered calls',
          icon: Icons.timer_outlined,
        ),
        _StatCardData(
          label: 'Total duration',
          value: formatReportDuration(calls.totalDurationSeconds),
          subtitle: 'Talk time',
          icon: Icons.schedule_outlined,
        ),
      ],
    );
  }
}

class _ChatSummarySection extends StatelessWidget {
  const _ChatSummarySection({required this.report});

  final DoctorReportSummary report;

  @override
  Widget build(BuildContext context) {
    final chat = report.chat;
    final avgResponse = chat.averageResponseSeconds;
    return _SummarySection(
      title: 'Chat',
      cards: [
        _StatCardData(
          label: 'Messages sent',
          value: '${chat.messagesSent}',
          subtitle: 'From you',
          icon: Icons.outbox_outlined,
        ),
        _StatCardData(
          label: 'Messages received',
          value: '${chat.messagesReceived}',
          subtitle: 'From patients',
          icon: Icons.inbox_outlined,
        ),
        _StatCardData(
          label: 'Active chats',
          value: '${chat.activeConversations}',
          subtitle: 'Conversations',
          icon: Icons.forum_outlined,
        ),
        _StatCardData(
          label: 'Unread chats',
          value: '${chat.unreadConversations}',
          subtitle: 'Need reply',
          icon: Icons.mark_unread_chat_alt_outlined,
        ),
        if (avgResponse != null)
          _StatCardData(
            label: 'Avg response',
            value: formatReportDuration(avgResponse),
            subtitle: 'Patient to reply',
            icon: Icons.speed_outlined,
          ),
      ],
    );
  }
}

class _SummarySection extends StatelessWidget {
  const _SummarySection({
    required this.title,
    required this.cards,
  });

  final String title;
  final List<_StatCardData> cards;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: AppTextStyles.heading4.copyWith(
            color: AppColors.secondary,
            fontWeight: AppFonts.light,
            fontSize: 16.sp,
          ),
        ),
        SizedBox(height: 10.h),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final crossAxisCount = width >= 700 ? 3 : 2;
            final spacing = 12.w;
            final cardWidth =
                (width - spacing * (crossAxisCount - 1)) / crossAxisCount;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: cards
                  .map(
                    (card) => SizedBox(
                      width: cardWidth,
                      child: _StatCard(data: card),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _StatCardData {
  const _StatCardData({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.data});

  final _StatCardData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(data.icon, color: AppColors.primary, size: 18.sp),
          ),
          SizedBox(height: 12.h),
          Text(
            data.label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textMuted,
              fontSize: 12.sp,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            data.value,
            style: AppTextStyles.heading3.copyWith(
              color: AppColors.secondary,
              fontSize: 22.sp,
              fontWeight: AppFonts.medium,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            data.subtitle,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textMuted,
              fontSize: 11.sp,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 48.h, horizontal: 8.w),
      child: Column(
        children: [
          Container(
            width: 64.w,
            height: 64.w,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Icon(
              Icons.insights_outlined,
              color: AppColors.primary,
              size: 28.sp,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'No activity in this period',
            style: AppTextStyles.bodyLarge.copyWith(
              color: AppColors.secondary,
              fontWeight: AppFonts.medium,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Patients, consultations, calls, chat, and revenue will appear here once you have activity in the selected dates.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMuted,
              height: 1.45,
            ),
          ),
          SizedBox(height: 20.h),
          const _ZeroSnapshot(),
        ],
      ),
    );
  }
}

class _ZeroSnapshot extends StatelessWidget {
  const _ZeroSnapshot();

  @override
  Widget build(BuildContext context) {
    final empty = DoctorReportSummary.empty();
    return Column(
      children: [
        _PatientSummarySection(report: empty),
        SizedBox(height: 16.h),
        _AppointmentSummarySection(report: empty),
        SizedBox(height: 16.h),
        _RevenueSummarySection(report: empty),
        SizedBox(height: 16.h),
        _CallsSummarySection(report: empty),
        SizedBox(height: 16.h),
        _ChatSummarySection(report: empty),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<bool> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(20.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppErrorBox(message: message),
          SizedBox(height: 20.h),
          AppButton(
            label: 'Retry',
            onPressed: () => onRetry(),
          ),
        ],
      ),
    );
  }
}

String formatUsd(double amount) {
  final safe = amount.isFinite ? amount : 0.0;
  if (safe == safe.roundToDouble()) {
    return '\$${safe.toStringAsFixed(0)}';
  }
  return '\$${safe.toStringAsFixed(2)}';
}

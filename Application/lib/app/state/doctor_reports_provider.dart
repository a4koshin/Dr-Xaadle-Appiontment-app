import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/doctor_report_model.dart';
import '../services/doctor_service.dart';
import 'provider_error_helper.dart';

class DoctorReportsProvider extends ChangeNotifier {
  DoctorReportsProvider({required this.doctorService});

  final DoctorService doctorService;

  DoctorReportPeriod period = DoctorReportPeriod.week;
  DoctorReportGranularity granularity = DoctorReportGranularity.daily;
  DoctorReportChartMetric chartMetric = DoctorReportChartMetric.revenue;
  DateTimeRangeLocal? customRange;
  DoctorReportSummary? report;
  DoctorReportAnalytics? analytics;
  DoctorReportComparison? comparison;
  DoctorReportYearlyBreakdown? yearlyBreakdown;
  DoctorReportDateRange? activeRange;
  bool isLoading = false;
  bool isLoadingAnalytics = false;
  bool isExporting = false;
  String? errorMessage;
  String? analyticsErrorMessage;
  String? exportMessage;

  Future<bool> loadReports({
    DoctorReportPeriod? selectedPeriod,
    DateTimeRangeLocal? selectedCustomRange,
    DoctorReportGranularity? selectedGranularity,
  }) async {
    if (selectedPeriod != null) {
      period = selectedPeriod;
      if (selectedGranularity == null) {
        granularity = normalizeGranularityForMetric(
          metric: chartMetric,
          granularity: defaultGranularityForPeriod(period),
        );
      }
    }
    if (selectedCustomRange != null) {
      customRange = selectedCustomRange;
      period = DoctorReportPeriod.custom;
      if (selectedGranularity == null) {
        granularity = normalizeGranularityForMetric(
          metric: chartMetric,
          granularity: defaultGranularityForPeriod(period),
        );
      }
    }
    if (selectedGranularity != null) {
      granularity = normalizeGranularityForMetric(
        metric: chartMetric,
        granularity: selectedGranularity,
      );
    } else {
      granularity = normalizeGranularityForMetric(
        metric: chartMetric,
        granularity: granularity,
      );
    }

    if (period == DoctorReportPeriod.custom && customRange == null) {
      errorMessage = 'Choose a custom date range.';
      notifyListeners();
      return false;
    }

    final range = resolveDoctorReportRange(
      period,
      customRange: customRange,
    );
    activeRange = range;

    isLoading = true;
    isLoadingAnalytics = true;
    errorMessage = null;
    analyticsErrorMessage = null;
    exportMessage = null;
    comparison = null;
    yearlyBreakdown = null;
    notifyListeners();

    try {
      final futures = <Future<dynamic>>[
        doctorService.getReports(
          startDate: range.startDateApi,
          endDate: range.endDateApi,
        ),
        doctorService.getReportAnalytics(
          startDate: range.startDateApi,
          endDate: range.endDateApi,
          granularity: granularity,
        ),
      ];

      if (period == DoctorReportPeriod.month) {
        futures.add(
          doctorService.getReportComparison(
            startDate: range.startDateApi,
            endDate: range.endDateApi,
          ),
        );
      }
      if (period == DoctorReportPeriod.year) {
        futures.add(
          doctorService.getYearlyBreakdown(year: range.start.year),
        );
      }

      final results = await Future.wait(futures);

      report = results[0] as DoctorReportSummary;
      analytics = results[1] as DoctorReportAnalytics;
      if (period == DoctorReportPeriod.month && results.length > 2) {
        comparison = results[2] as DoctorReportComparison;
      }
      if (period == DoctorReportPeriod.year && results.length > 2) {
        yearlyBreakdown = results[2] as DoctorReportYearlyBreakdown;
      }
      isLoading = false;
      isLoadingAnalytics = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      isLoadingAnalytics = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> setGranularity(DoctorReportGranularity value) {
    return loadReports(selectedGranularity: value);
  }

  Future<void> setChartMetric(DoctorReportChartMetric metric) async {
    if (chartMetric == metric) {
      return;
    }
    chartMetric = metric;
    final normalized = normalizeGranularityForMetric(
      metric: chartMetric,
      granularity: granularity,
    );
    if (normalized != granularity) {
      await loadReports(selectedGranularity: normalized);
      return;
    }
    notifyListeners();
  }

  Future<Uint8List?> exportPdf() async {
    final range = activeRange;
    if (range == null) {
      exportMessage = 'No report period selected.';
      notifyListeners();
      return null;
    }
    isExporting = true;
    exportMessage = null;
    notifyListeners();
    try {
      final bytes = await doctorService.exportReportPdf(
        startDate: range.startDateApi,
        endDate: range.endDateApi,
      );
      isExporting = false;
      notifyListeners();
      return bytes;
    } catch (error) {
      isExporting = false;
      exportMessage = getProviderErrorMessage(error);
      notifyListeners();
      return null;
    }
  }

  Future<bool> exportCsvToClipboard() async {
    final range = activeRange;
    if (range == null) {
      exportMessage = 'No report period selected.';
      notifyListeners();
      return false;
    }
    isExporting = true;
    exportMessage = null;
    notifyListeners();
    try {
      final csv = await doctorService.exportReportCsv(
        startDate: range.startDateApi,
        endDate: range.endDateApi,
      );
      await Clipboard.setData(ClipboardData(text: csv));
      isExporting = false;
      exportMessage = 'CSV copied to clipboard.';
      notifyListeners();
      return true;
    } catch (error) {
      isExporting = false;
      exportMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> retry() => loadReports();
}

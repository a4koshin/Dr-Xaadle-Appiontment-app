import 'package:dr_xaadle/app/models/doctor_report_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveDoctorReportRange', () {
    final now = DateTime(2026, 9, 2, 15, 30);

    test('today uses the current local day', () {
      final range = resolveDoctorReportRange(
        DoctorReportPeriod.today,
        now: now,
      );
      expect(range.startDateApi, '2026-09-02');
      expect(range.endDateApi, '2026-09-02');
    });

    test('this week starts on Monday', () {
      // 2026-09-02 is a Wednesday.
      final range = resolveDoctorReportRange(
        DoctorReportPeriod.week,
        now: now,
      );
      expect(range.startDateApi, '2026-08-31');
      expect(range.endDateApi, '2026-09-02');
    });

    test('this month starts on the 1st', () {
      final range = resolveDoctorReportRange(
        DoctorReportPeriod.month,
        now: now,
      );
      expect(range.startDateApi, '2026-09-01');
      expect(range.endDateApi, '2026-09-02');
    });

    test('this year starts on Jan 1', () {
      final range = resolveDoctorReportRange(
        DoctorReportPeriod.year,
        now: now,
      );
      expect(range.startDateApi, '2026-01-01');
      expect(range.endDateApi, '2026-09-02');
    });

    test('custom range normalizes inverted dates', () {
      final range = resolveDoctorReportRange(
        DoctorReportPeriod.custom,
        now: now,
        customRange: DateTimeRangeLocal(
          start: DateTime(2026, 9, 10),
          end: DateTime(2026, 9, 1),
        ),
      );
      expect(range.startDateApi, '2026-09-01');
      expect(range.endDateApi, '2026-09-10');
    });
  });

  group('DoctorReportSummary.fromJson', () {
    test('parses API payload and treats missing values as zero', () {
      final summary = DoctorReportSummary.fromJson({
        'period': {
          'start': '2026-09-01T00:00:00.000',
          'end': '2026-09-02T23:59:59.999',
        },
        'patients': {
          'total': 4,
          'new': 1,
          'returning': 3,
          'uniqueServed': 2,
        },
        'appointments': {
          'total': 5,
          'completed': 2,
          'cancelled': 1,
          'pending': 1,
          'missed': 1,
        },
        'calls': {
          'total': 3,
          'audio': 2,
          'video': 1,
          'answered': 1,
          'missed': 1,
          'rejected': 1,
          'averageDurationSeconds': 90,
          'totalDurationSeconds': 90,
        },
        'chat': {
          'messagesSent': 4,
          'messagesReceived': 6,
          'activeConversations': 2,
          'unreadConversations': 1,
          'averageResponseSeconds': 45,
        },
        'revenue': {'gross': 40, 'refunds': 5, 'fees': 0, 'net': 35},
      });

      expect(summary.patients.total, 4);
      expect(summary.patients.newPatients, 1);
      expect(summary.patients.returningPatients, 3);
      expect(summary.patients.uniqueServed, 2);
      expect(summary.consultations.completed, 2);
      expect(summary.calls.audio, 2);
      expect(summary.calls.answered, 1);
      expect(summary.chat.messagesSent, 4);
      expect(summary.chat.averageResponseSeconds, 45);
      expect(summary.revenue.gross, 40);
      expect(summary.revenue.net, 35);
      expect(summary.isEmpty, isFalse);
    });

    test('derives returning patients when API omits the field', () {
      final summary = DoctorReportSummary.fromJson({
        'patients': {'total': 5, 'new': 2, 'uniqueServed': 4},
        'consultations': {
          'total': 5,
          'completed': 2,
          'cancelled': 1,
          'pending': 1,
          'missed': 1,
        },
        'revenue': {'gross': 0, 'refunds': 0, 'fees': 0, 'net': 0},
      });
      expect(summary.patients.returningPatients, 3);
      expect(summary.calls.total, 0);
      expect(summary.chat.averageResponseSeconds, isNull);
    });

    test('handles null and non-finite numbers as zero', () {
      final summary = DoctorReportSummary.fromJson({
        'patients': {'total': null, 'new': double.nan, 'uniqueServed': null},
        'consultations': null,
        'calls': null,
        'chat': {'averageResponseSeconds': null},
        'revenue': {
          'gross': null,
          'refunds': double.infinity,
          'fees': null,
          'net': null,
        },
      });

      expect(summary.patients.total, 0);
      expect(summary.patients.newPatients, 0);
      expect(summary.patients.returningPatients, 0);
      expect(summary.consultations.total, 0);
      expect(summary.calls.total, 0);
      expect(summary.chat.messagesSent, 0);
      expect(summary.chat.averageResponseSeconds, isNull);
      expect(summary.revenue.gross, 0);
      expect(summary.revenue.refunds, 0);
      expect(summary.revenue.net, 0);
      expect(summary.isEmpty, isTrue);
    });

    test('formatReportDuration formats seconds compactly', () {
      expect(formatReportDuration(45), '45s');
      expect(formatReportDuration(125), '2m 5s');
      expect(formatReportDuration(3725), '1h 2m');
    });

    test('formatReportPercentChange never shows Infinity', () {
      expect(formatReportPercentChange(null), 'No previous data');
      expect(formatReportPercentChange(double.infinity), 'No previous data');
      expect(formatReportPercentChange(25), '+25%');
      expect(formatReportPercentChange(-10.5), '-10.5%');
    });

    test('parses comparison and yearly breakdown payloads', () {
      final comparison = DoctorReportComparison.fromJson({
        'changes': {
          'revenue': {'current': 40, 'previous': 0, 'percentChange': null},
          'patients': {'current': 5, 'previous': 4, 'percentChange': 25},
        },
      });
      expect(comparison.changes['revenue']!.hasPreviousData, isFalse);
      expect(
        formatReportPercentChange(comparison.changes['revenue']!.percentChange),
        'No previous data',
      );
      expect(comparison.changes['patients']!.percentChange, 25);

      final yearly = DoctorReportYearlyBreakdown.fromJson({
        'year': 2026,
        'months': [
          {
            'month': 1,
            'label': 'January',
            'patients': 2,
            'consultations': 3,
            'revenue': 15,
            'completed': 1,
            'cancelled': 0,
            'audioCalls': 1,
            'videoCalls': 0,
          },
        ],
      });
      expect(yearly.year, 2026);
      expect(yearly.months.first.label, 'January');
      expect(yearly.months.first.revenue, 15);
    });

    test('period labels cover daily monthly yearly custom', () {
      expect(DoctorReportPeriod.today.label, 'Daily');
      expect(DoctorReportPeriod.month.label, 'Monthly');
      expect(DoctorReportPeriod.year.label, 'Yearly');
      expect(DoctorReportPeriod.custom.label, 'Custom');
    });
  });

  group('DoctorReportAnalytics.fromJson', () {
    test('parses series points for charts', () {
      final analytics = DoctorReportAnalytics.fromJson({
        'granularity': 'daily',
        'series': [
          {
            'key': '2026-09-01',
            'label': '2026-09-01',
            'revenue': 25,
            'newPatients': 2,
            'consultations': {
              'completed': 2,
              'cancelled': 1,
              'missed': 0,
            },
          },
          {
            'key': '2026-09-02',
            'label': '2026-09-02',
            'revenue': 0,
            'newPatients': 0,
            'consultations': {
              'completed': 0,
              'cancelled': 0,
              'missed': 0,
            },
          },
        ],
      });

      expect(analytics.granularity, DoctorReportGranularity.daily);
      expect(analytics.series, hasLength(2));
      expect(analytics.series.first.revenue, 25);
      expect(analytics.series.first.newPatients, 2);
      expect(analytics.series.first.consultations.completed, 2);
      expect(analytics.hasChartData, isTrue);
      expect(analytics.hasPatientGrowthData, isTrue);
    });

    test('treats all-zero series as empty chart data', () {
      final analytics = DoctorReportAnalytics.fromJson({
        'granularity': 'monthly',
        'series': [
          {
            'key': '2026-09',
            'label': '2026-09',
            'revenue': 0,
            'newPatients': 0,
            'consultations': {
              'completed': 0,
              'cancelled': 0,
              'missed': 0,
            },
          },
        ],
      });
      expect(analytics.hasChartData, isFalse);
      expect(analytics.hasPatientGrowthData, isFalse);
    });

    test('normalizeGranularityForMetric forces monthly for patient growth', () {
      expect(
        normalizeGranularityForMetric(
          metric: DoctorReportChartMetric.patientGrowth,
          granularity: DoctorReportGranularity.daily,
        ),
        DoctorReportGranularity.monthly,
      );
      expect(
        normalizeGranularityForMetric(
          metric: DoctorReportChartMetric.patientGrowth,
          granularity: DoctorReportGranularity.yearly,
        ),
        DoctorReportGranularity.yearly,
      );
    });
  });
}

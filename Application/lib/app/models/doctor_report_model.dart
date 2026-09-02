import 'json_utils.dart';

enum DoctorReportPeriod {
  today('Daily'),
  week('This Week'),
  month('Monthly'),
  year('Yearly'),
  custom('Custom');

  const DoctorReportPeriod(this.label);

  final String label;
}

class DoctorReportDateRange {
  const DoctorReportDateRange({
    required this.start,
    required this.end,
  });

  final DateTime start;
  final DateTime end;

  String get startDateApi => formatReportApiDate(start);
  String get endDateApi => formatReportApiDate(end);
}

/// Local calendar ranges aligned with the backend local-day strategy.
DoctorReportDateRange resolveDoctorReportRange(
  DoctorReportPeriod period, {
  DateTime? now,
  DateTimeRangeLocal? customRange,
}) {
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);

  switch (period) {
    case DoctorReportPeriod.today:
      return DoctorReportDateRange(start: today, end: today);
    case DoctorReportPeriod.week:
      final weekStart = today.subtract(Duration(days: today.weekday - 1));
      return DoctorReportDateRange(start: weekStart, end: today);
    case DoctorReportPeriod.month:
      return DoctorReportDateRange(
        start: DateTime(today.year, today.month, 1),
        end: today,
      );
    case DoctorReportPeriod.year:
      return DoctorReportDateRange(
        start: DateTime(today.year, 1, 1),
        end: today,
      );
    case DoctorReportPeriod.custom:
      final range = customRange;
      if (range == null) {
        return DoctorReportDateRange(start: today, end: today);
      }
      final start = DateTime(range.start.year, range.start.month, range.start.day);
      final end = DateTime(range.end.year, range.end.month, range.end.day);
      if (start.isAfter(end)) {
        return DoctorReportDateRange(start: end, end: start);
      }
      return DoctorReportDateRange(start: start, end: end);
  }
}

/// Lightweight date range without depending on Flutter material.
class DateTimeRangeLocal {
  const DateTimeRangeLocal({required this.start, required this.end});

  final DateTime start;
  final DateTime end;
}

String formatReportApiDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

class DoctorReportPatients {
  const DoctorReportPatients({
    required this.total,
    required this.newPatients,
    required this.returningPatients,
    required this.uniqueServed,
  });

  final int total;
  final int newPatients;
  final int returningPatients;
  final int uniqueServed;

  factory DoctorReportPatients.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const DoctorReportPatients(
        total: 0,
        newPatients: 0,
        returningPatients: 0,
        uniqueServed: 0,
      );
    }
    final total = _safeInt(json['total']);
    final newPatients = _safeInt(json['new']);
    final returning = json['returning'] != null
        ? _safeInt(json['returning'])
        : (total - newPatients).clamp(0, total);
    return DoctorReportPatients(
      total: total,
      newPatients: newPatients,
      returningPatients: returning,
      uniqueServed: _safeInt(json['uniqueServed']),
    );
  }
}

class DoctorReportConsultations {
  const DoctorReportConsultations({
    required this.total,
    required this.completed,
    required this.cancelled,
    required this.pending,
    required this.missed,
  });

  final int total;
  final int completed;
  final int cancelled;
  final int pending;
  final int missed;

  factory DoctorReportConsultations.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const DoctorReportConsultations(
        total: 0,
        completed: 0,
        cancelled: 0,
        pending: 0,
        missed: 0,
      );
    }
    return DoctorReportConsultations(
      total: _safeInt(json['total']),
      completed: _safeInt(json['completed']),
      cancelled: _safeInt(json['cancelled']),
      pending: _safeInt(json['pending']),
      missed: _safeInt(json['missed']),
    );
  }
}

class DoctorReportRevenue {
  const DoctorReportRevenue({
    required this.gross,
    required this.refunds,
    required this.fees,
    required this.net,
  });

  final double gross;
  final double refunds;
  final double fees;
  final double net;

  factory DoctorReportRevenue.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const DoctorReportRevenue(
        gross: 0,
        refunds: 0,
        fees: 0,
        net: 0,
      );
    }
    return DoctorReportRevenue(
      gross: _safeDouble(json['gross']),
      refunds: _safeDouble(json['refunds']),
      fees: _safeDouble(json['fees']),
      net: _safeDouble(json['net']),
    );
  }
}

class DoctorReportCalls {
  const DoctorReportCalls({
    required this.total,
    required this.audio,
    required this.video,
    required this.answered,
    required this.missed,
    required this.rejected,
    required this.averageDurationSeconds,
    required this.totalDurationSeconds,
  });

  final int total;
  final int audio;
  final int video;
  final int answered;
  final int missed;
  final int rejected;
  final int averageDurationSeconds;
  final int totalDurationSeconds;

  factory DoctorReportCalls.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const DoctorReportCalls(
        total: 0,
        audio: 0,
        video: 0,
        answered: 0,
        missed: 0,
        rejected: 0,
        averageDurationSeconds: 0,
        totalDurationSeconds: 0,
      );
    }
    return DoctorReportCalls(
      total: _safeInt(json['total']),
      audio: _safeInt(json['audio']),
      video: _safeInt(json['video']),
      answered: _safeInt(json['answered']),
      missed: _safeInt(json['missed']),
      rejected: _safeInt(json['rejected']),
      averageDurationSeconds: _safeInt(json['averageDurationSeconds']),
      totalDurationSeconds: _safeInt(json['totalDurationSeconds']),
    );
  }
}

class DoctorReportChat {
  const DoctorReportChat({
    required this.messagesSent,
    required this.messagesReceived,
    required this.activeConversations,
    required this.unreadConversations,
    required this.averageResponseSeconds,
  });

  final int messagesSent;
  final int messagesReceived;
  final int activeConversations;
  final int unreadConversations;
  final int? averageResponseSeconds;

  factory DoctorReportChat.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const DoctorReportChat(
        messagesSent: 0,
        messagesReceived: 0,
        activeConversations: 0,
        unreadConversations: 0,
        averageResponseSeconds: null,
      );
    }
    final rawAvg = json['averageResponseSeconds'];
    return DoctorReportChat(
      messagesSent: _safeInt(json['messagesSent']),
      messagesReceived: _safeInt(json['messagesReceived']),
      activeConversations: _safeInt(json['activeConversations']),
      unreadConversations: _safeInt(json['unreadConversations']),
      averageResponseSeconds: rawAvg == null ? null : _safeInt(rawAvg),
    );
  }
}

String formatReportDuration(int totalSeconds) {
  final seconds = totalSeconds < 0 ? 0 : totalSeconds;
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  final rem = seconds % 60;
  if (hours > 0) {
    return '${hours}h ${minutes}m';
  }
  if (minutes > 0) {
    return '${minutes}m ${rem}s';
  }
  return '${rem}s';
}

class DoctorReportSummary {
  const DoctorReportSummary({
    required this.periodStart,
    required this.periodEnd,
    required this.patients,
    required this.consultations,
    required this.revenue,
    required this.calls,
    required this.chat,
  });

  final DateTime? periodStart;
  final DateTime? periodEnd;
  final DoctorReportPatients patients;
  final DoctorReportConsultations consultations;
  final DoctorReportRevenue revenue;
  final DoctorReportCalls calls;
  final DoctorReportChat chat;

  bool get isEmpty =>
      patients.total == 0 &&
      consultations.total == 0 &&
      revenue.gross == 0 &&
      revenue.net == 0 &&
      calls.total == 0 &&
      chat.messagesSent == 0 &&
      chat.messagesReceived == 0;

  factory DoctorReportSummary.fromJson(Map<String, dynamic> json) {
    final period = json['period'];
    Map<String, dynamic>? periodMap;
    if (period is Map<String, dynamic>) {
      periodMap = period;
    }

    final consultationsJson = json['appointments'] is Map<String, dynamic>
        ? json['appointments'] as Map<String, dynamic>
        : json['consultations'] is Map<String, dynamic>
            ? json['consultations'] as Map<String, dynamic>
            : null;

    return DoctorReportSummary(
      periodStart: periodMap == null
          ? null
          : parseDateTimeOrNull(periodMap['start']),
      periodEnd:
          periodMap == null ? null : parseDateTimeOrNull(periodMap['end']),
      patients: DoctorReportPatients.fromJson(
        json['patients'] is Map<String, dynamic>
            ? json['patients'] as Map<String, dynamic>
            : null,
      ),
      consultations: DoctorReportConsultations.fromJson(consultationsJson),
      revenue: DoctorReportRevenue.fromJson(
        json['revenue'] is Map<String, dynamic>
            ? json['revenue'] as Map<String, dynamic>
            : null,
      ),
      calls: DoctorReportCalls.fromJson(
        json['calls'] is Map<String, dynamic>
            ? json['calls'] as Map<String, dynamic>
            : null,
      ),
      chat: DoctorReportChat.fromJson(
        json['chat'] is Map<String, dynamic>
            ? json['chat'] as Map<String, dynamic>
            : null,
      ),
    );
  }

  factory DoctorReportSummary.empty() {
    return const DoctorReportSummary(
      periodStart: null,
      periodEnd: null,
      patients: DoctorReportPatients(
        total: 0,
        newPatients: 0,
        returningPatients: 0,
        uniqueServed: 0,
      ),
      consultations: DoctorReportConsultations(
        total: 0,
        completed: 0,
        cancelled: 0,
        pending: 0,
        missed: 0,
      ),
      revenue: DoctorReportRevenue(
        gross: 0,
        refunds: 0,
        fees: 0,
        net: 0,
      ),
      calls: DoctorReportCalls(
        total: 0,
        audio: 0,
        video: 0,
        answered: 0,
        missed: 0,
        rejected: 0,
        averageDurationSeconds: 0,
        totalDurationSeconds: 0,
      ),
      chat: DoctorReportChat(
        messagesSent: 0,
        messagesReceived: 0,
        activeConversations: 0,
        unreadConversations: 0,
        averageResponseSeconds: null,
      ),
    );
  }
}

int _safeInt(dynamic value) {
  if (value == null) {
    return 0;
  }
  if (value is num) {
    if (!value.isFinite) {
      return 0;
    }
    return value.toInt();
  }
  return int.tryParse(value.toString()) ?? 0;
}

double _safeDouble(dynamic value) {
  if (value == null) {
    return 0;
  }
  if (value is num) {
    if (!value.isFinite) {
      return 0;
    }
    return value.toDouble();
  }
  return double.tryParse(value.toString()) ?? 0;
}

enum DoctorReportGranularity {
  daily('daily', 'Daily'),
  weekly('weekly', 'Weekly'),
  monthly('monthly', 'Monthly'),
  yearly('yearly', 'Yearly');

  const DoctorReportGranularity(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

enum DoctorReportChartMetric { revenue, consultations, patientGrowth }

DoctorReportGranularity defaultGranularityForPeriod(DoctorReportPeriod period) {
  switch (period) {
    case DoctorReportPeriod.today:
    case DoctorReportPeriod.week:
      return DoctorReportGranularity.daily;
    case DoctorReportPeriod.month:
      return DoctorReportGranularity.daily;
    case DoctorReportPeriod.year:
      return DoctorReportGranularity.monthly;
    case DoctorReportPeriod.custom:
      return DoctorReportGranularity.weekly;
  }
}

DoctorReportGranularity normalizeGranularityForMetric({
  required DoctorReportChartMetric metric,
  required DoctorReportGranularity granularity,
}) {
  if (metric != DoctorReportChartMetric.patientGrowth) {
    return granularity;
  }
  if (granularity == DoctorReportGranularity.yearly) {
    return DoctorReportGranularity.yearly;
  }
  return DoctorReportGranularity.monthly;
}

class DoctorReportSeriesConsultations {
  const DoctorReportSeriesConsultations({
    required this.completed,
    required this.cancelled,
    required this.missed,
  });

  final int completed;
  final int cancelled;
  final int missed;

  int get total => completed + cancelled + missed;

  factory DoctorReportSeriesConsultations.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const DoctorReportSeriesConsultations(
        completed: 0,
        cancelled: 0,
        missed: 0,
      );
    }
    return DoctorReportSeriesConsultations(
      completed: _safeInt(json['completed']),
      cancelled: _safeInt(json['cancelled']),
      missed: _safeInt(json['missed']),
    );
  }
}

class DoctorReportSeriesPoint {
  const DoctorReportSeriesPoint({
    required this.key,
    required this.label,
    required this.revenue,
    required this.newPatients,
    required this.consultations,
  });

  final String key;
  final String label;
  final double revenue;
  final int newPatients;
  final DoctorReportSeriesConsultations consultations;

  factory DoctorReportSeriesPoint.fromJson(Map<String, dynamic> json) {
    return DoctorReportSeriesPoint(
      key: json['key'] as String? ?? '',
      label: json['label'] as String? ?? '',
      revenue: _safeDouble(json['revenue']),
      newPatients: _safeInt(json['newPatients']),
      consultations: DoctorReportSeriesConsultations.fromJson(
        json['consultations'] is Map<String, dynamic>
            ? json['consultations'] as Map<String, dynamic>
            : null,
      ),
    );
  }
}

class DoctorReportAnalytics {
  const DoctorReportAnalytics({
    required this.granularity,
    required this.series,
  });

  final DoctorReportGranularity granularity;
  final List<DoctorReportSeriesPoint> series;

  bool get hasChartData {
    for (final point in series) {
      if (point.revenue > 0 ||
          point.consultations.total > 0 ||
          point.newPatients > 0) {
        return true;
      }
    }
    return false;
  }

  bool get hasPatientGrowthData {
    for (final point in series) {
      if (point.newPatients > 0) {
        return true;
      }
    }
    return false;
  }

  factory DoctorReportAnalytics.fromJson(Map<String, dynamic> json) {
    final granularityRaw = json['granularity'] as String? ?? 'daily';
    final granularity = DoctorReportGranularity.values.firstWhere(
      (value) => value.apiValue == granularityRaw,
      orElse: () => DoctorReportGranularity.daily,
    );

    final seriesJson = json['series'];
    final series = <DoctorReportSeriesPoint>[];
    if (seriesJson is List) {
      for (final item in seriesJson) {
        if (item is Map<String, dynamic>) {
          series.add(DoctorReportSeriesPoint.fromJson(item));
        }
      }
    }

    return DoctorReportAnalytics(
      granularity: granularity,
      series: series,
    );
  }

  factory DoctorReportAnalytics.empty(DoctorReportGranularity granularity) {
    return DoctorReportAnalytics(granularity: granularity, series: const []);
  }
}

class DoctorReportMetricChange {
  const DoctorReportMetricChange({
    required this.current,
    required this.previous,
    required this.percentChange,
  });

  final double current;
  final double previous;
  final double? percentChange;

  bool get hasPreviousData => percentChange != null;

  factory DoctorReportMetricChange.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const DoctorReportMetricChange(
        current: 0,
        previous: 0,
        percentChange: null,
      );
    }
    final rawPercent = json['percentChange'];
    double? percent;
    if (rawPercent != null) {
      final parsed = _safeDouble(rawPercent);
      percent = parsed.isFinite ? parsed : null;
    }
    // Backend sends null when previous is 0 — never invent Infinity.
    if (json['previous'] == 0 || json['previous'] == 0.0) {
      percent = null;
    }
    return DoctorReportMetricChange(
      current: _safeDouble(json['current']),
      previous: _safeDouble(json['previous']),
      percentChange: percent,
    );
  }
}

class DoctorReportComparison {
  const DoctorReportComparison({
    required this.changes,
  });

  final Map<String, DoctorReportMetricChange> changes;

  factory DoctorReportComparison.fromJson(Map<String, dynamic> json) {
    final raw = json['changes'];
    final map = <String, DoctorReportMetricChange>{};
    if (raw is Map<String, dynamic>) {
      for (final entry in raw.entries) {
        if (entry.value is Map<String, dynamic>) {
          map[entry.key] = DoctorReportMetricChange.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      }
    }
    return DoctorReportComparison(changes: map);
  }
}

class DoctorReportYearMonthRow {
  const DoctorReportYearMonthRow({
    required this.month,
    required this.label,
    required this.patients,
    required this.consultations,
    required this.revenue,
    required this.completed,
    required this.cancelled,
    required this.audioCalls,
    required this.videoCalls,
  });

  final int month;
  final String label;
  final int patients;
  final int consultations;
  final double revenue;
  final int completed;
  final int cancelled;
  final int audioCalls;
  final int videoCalls;

  factory DoctorReportYearMonthRow.fromJson(Map<String, dynamic> json) {
    return DoctorReportYearMonthRow(
      month: _safeInt(json['month']),
      label: json['label'] as String? ?? '',
      patients: _safeInt(json['patients']),
      consultations: _safeInt(json['consultations']),
      revenue: _safeDouble(json['revenue']),
      completed: _safeInt(json['completed']),
      cancelled: _safeInt(json['cancelled']),
      audioCalls: _safeInt(json['audioCalls']),
      videoCalls: _safeInt(json['videoCalls']),
    );
  }
}

class DoctorReportYearlyBreakdown {
  const DoctorReportYearlyBreakdown({
    required this.year,
    required this.months,
  });

  final int year;
  final List<DoctorReportYearMonthRow> months;

  factory DoctorReportYearlyBreakdown.fromJson(Map<String, dynamic> json) {
    final monthsJson = json['months'];
    final months = <DoctorReportYearMonthRow>[];
    if (monthsJson is List) {
      for (final item in monthsJson) {
        if (item is Map<String, dynamic>) {
          months.add(DoctorReportYearMonthRow.fromJson(item));
        }
      }
    }
    return DoctorReportYearlyBreakdown(
      year: _safeInt(json['year']),
      months: months,
    );
  }
}

String formatReportPercentChange(double? percentChange) {
  if (percentChange == null || !percentChange.isFinite) {
    return 'No previous data';
  }
  final sign = percentChange > 0 ? '+' : '';
  final text = percentChange == percentChange.roundToDouble()
      ? percentChange.toStringAsFixed(0)
      : percentChange.toStringAsFixed(1);
  return '$sign$text%';
}

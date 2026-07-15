import 'json_utils.dart';

enum DoctorEarningsPeriod {
  week('week', 'Last 7 days'),
  month('month', 'Last 30 days'),
  all('all', 'All time');

  const DoctorEarningsPeriod(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

class EarningsBreakdownItem {
  const EarningsBreakdownItem({
    required this.date,
    required this.amount,
    required this.patientName,
  });

  final DateTime date;
  final double amount;
  final String patientName;

  factory EarningsBreakdownItem.fromJson(Map<String, dynamic> json) {
    return EarningsBreakdownItem(
      date: parseDateTime(json['date']),
      amount: parseDouble(json['amount']),
      patientName: json['patientName'] as String? ?? 'Patient',
    );
  }
}

class DoctorEarningsData {
  const DoctorEarningsData({
    required this.totalEarnings,
    required this.appointmentCount,
    this.breakdown = const [],
  });

  final double totalEarnings;
  final int appointmentCount;
  final List<EarningsBreakdownItem> breakdown;

  factory DoctorEarningsData.fromJson(Map<String, dynamic> json) {
    final breakdown = <EarningsBreakdownItem>[];
    final breakdownJson = json['breakdown'];
    if (breakdownJson is List) {
      for (final item in breakdownJson) {
        if (item is Map<String, dynamic>) {
          breakdown.add(EarningsBreakdownItem.fromJson(item));
        }
      }
    }

    return DoctorEarningsData(
      totalEarnings: parseDouble(json['totalEarnings']),
      appointmentCount: parseInt(json['appointmentCount']),
      breakdown: breakdown,
    );
  }
}

import '../models/appointment_model.dart';
import '../models/doctor_earnings_model.dart';
import '../models/prescription_model.dart';
import 'api_client.dart';
import 'api_response_parser.dart';

/// Patient home dashboard API.
class HomeService {
  HomeService({required this._apiClient});

  final ApiClient _apiClient;

  Future<PatientHomeData> getPatientHome() async {
    final response = await _apiClient.dio.get('/home/patient');
    final data = ApiResponseParser.readMap(response.data);

    AppointmentModel? upcomingAppointment;
    final upcomingJson = data['upcomingAppointment'];
    if (upcomingJson is Map<String, dynamic>) {
      upcomingAppointment = AppointmentModel.fromJson(upcomingJson);
    }

    PrescriptionModel? lastPrescription;
    final prescriptionJson = data['lastPrescription'];
    if (prescriptionJson is Map<String, dynamic>) {
      lastPrescription = PrescriptionModel.fromJson(prescriptionJson);
    }

    int? countdownMs;
    final countdownValue = data['countdownMs'];
    if (countdownValue is int) {
      countdownMs = countdownValue;
    } else if (countdownValue is num) {
      countdownMs = countdownValue.toInt();
    }

    int unreadNotificationCount = 0;
    final unreadValue = data['unreadNotificationCount'];
    if (unreadValue is int) {
      unreadNotificationCount = unreadValue;
    } else if (unreadValue is num) {
      unreadNotificationCount = unreadValue.toInt();
    }

    return PatientHomeData(
      upcomingAppointment: upcomingAppointment,
      countdownMs: countdownMs,
      lastPrescription: lastPrescription,
      unreadNotificationCount: unreadNotificationCount,
    );
  }

  Future<DoctorHomeData> getDoctorHome() async {
    final response = await _apiClient.dio.get('/home/doctor');
    final data = ApiResponseParser.readMap(response.data);

    DoctorHomeStats stats = const DoctorHomeStats();
    final statsJson = data['stats'];
    if (statsJson is Map<String, dynamic>) {
      stats = DoctorHomeStats.fromJson(statsJson);
    }

    final todayAppointments = <AppointmentModel>[];
    final appointmentsJson = data['todayAppointments'];
    if (appointmentsJson is List) {
      for (final item in appointmentsJson) {
        if (item is Map<String, dynamic>) {
          todayAppointments.add(AppointmentModel.fromJson(item));
        }
      }
    }

    return DoctorHomeData(
      stats: stats,
      todayAppointments: todayAppointments,
    );
  }

  Future<DoctorEarningsData> getDoctorEarnings(DoctorEarningsPeriod period) async {
    final response = await _apiClient.dio.get(
      '/home/doctor/earnings',
      queryParameters: {'period': period.apiValue},
    );
    final data = ApiResponseParser.readMap(response.data);
    return DoctorEarningsData.fromJson(data);
  }
}

class PatientHomeData {
  const PatientHomeData({
    this.upcomingAppointment,
    this.countdownMs,
    this.lastPrescription,
    this.unreadNotificationCount = 0,
  });

  final AppointmentModel? upcomingAppointment;
  final int? countdownMs;
  final PrescriptionModel? lastPrescription;
  final int unreadNotificationCount;
}

class DoctorHomeStats {
  const DoctorHomeStats({
    this.pendingCount = 0,
    this.confirmedToday = 0,
    this.completedToday = 0,
    this.dailyEarnings = 0,
    this.totalPatients = 0,
  });

  final int pendingCount;
  final int confirmedToday;
  final int completedToday;
  final double dailyEarnings;
  final int totalPatients;

  factory DoctorHomeStats.fromJson(Map<String, dynamic> json) {
    double readMoney(dynamic value) {
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0;
      return 0;
    }

    int readInt(dynamic value) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    return DoctorHomeStats(
      pendingCount: readInt(json['pendingCount']),
      confirmedToday: readInt(json['confirmedToday']),
      completedToday: readInt(json['completedToday']),
      dailyEarnings: readMoney(json['dailyEarnings']),
      totalPatients: readInt(json['totalPatients']),
    );
  }
}

class DoctorHomeData {
  const DoctorHomeData({
    required this.stats,
    this.todayAppointments = const [],
  });

  final DoctorHomeStats stats;
  final List<AppointmentModel> todayAppointments;
}

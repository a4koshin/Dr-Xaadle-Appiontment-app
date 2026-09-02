import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/availability_model.dart';
import '../models/doctor_model.dart';
import '../models/doctor_patient_list_item.dart';
import '../models/doctor_report_model.dart';
import '../models/doctor_service_model.dart';
import '../models/user_model.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'api_response_parser.dart';

/// Doctor API calls: profile, slots, availability, services.
class DoctorService {
  DoctorService({required this._apiClient});

  final ApiClient _apiClient;

  Future<UserModel> getProfile() async {
    final response = await _apiClient.dio.get('/doctor/profile');
    final data = ApiResponseParser.readMap(response.data);
    return UserModel.fromJson(data);
  }

  Future<Map<String, dynamic>> getAvailableSlots(String date) async {
    final response = await _apiClient.dio.get(
      '/doctor/slots',
      queryParameters: {
        'date': date,
      },
    );
    return ApiResponseParser.readMap(response.data);
  }

  Future<List<AvailabilityModel>> updateAvailability(
    List<Map<String, dynamic>> slots,
  ) async {
    final response = await _apiClient.dio.put(
      '/doctor/availability',
      data: {
        'slots': slots,
      },
    );

    final list = ApiResponseParser.readList(response.data);
    final result = <AvailabilityModel>[];

    for (final item in list) {
      if (item is Map<String, dynamic>) {
        result.add(AvailabilityModel.fromJson(item));
      }
    }

    return result;
  }

  Future<DoctorModel> updateProfile(Map<String, dynamic> body) async {
    final response = await _apiClient.dio.patch('/doctor/profile', data: body);
    final data = ApiResponseParser.readMap(response.data);
    return DoctorModel.fromJson(data);
  }

  Future<DoctorModel> updateAcceptingStatus(bool isAccepting) async {
    final response = await _apiClient.dio.patch(
      '/doctor/status',
      data: {'isAcceptingConsultations': isAccepting},
    );
    final data = ApiResponseParser.readMap(response.data);
    return DoctorModel.fromJson(data);
  }

  Future<List<DoctorServiceModel>> getServices() async {
    final response = await _apiClient.dio.get('/doctor/services');
    final list = ApiResponseParser.readList(response.data);
    final result = <DoctorServiceModel>[];

    for (final item in list) {
      if (item is Map<String, dynamic>) {
        result.add(DoctorServiceModel.fromJson(item));
      }
    }

    return result;
  }

  Future<DoctorServiceModel> createService({
    required String title,
    required int durationMin,
    String? description,
  }) async {
    final body = <String, dynamic>{
      'title': title,
      'durationMin': durationMin,
    };

    if (description != null && description.isNotEmpty) {
      body['description'] = description;
    }

    final response = await _apiClient.dio.post('/doctor/services', data: body);
    final data = ApiResponseParser.readMap(response.data);
    return DoctorServiceModel.fromJson(data);
  }

  Future<DoctorServiceModel> updateService(
    String serviceId,
    Map<String, dynamic> body,
  ) async {
    final response = await _apiClient.dio.patch(
      '/doctor/services/$serviceId',
      data: body,
    );
    final data = ApiResponseParser.readMap(response.data);
    return DoctorServiceModel.fromJson(data);
  }

  Future<void> deleteService(String serviceId) async {
    await _apiClient.dio.delete('/doctor/services/$serviceId');
  }

  Future<List<DoctorPatientListItem>> getPatients() async {
    final response = await _apiClient.dio.get('/patients');
    final list = ApiResponseParser.readList(response.data);
    final result = <DoctorPatientListItem>[];

    for (final item in list) {
      if (item is Map<String, dynamic>) {
        result.add(DoctorPatientListItem.fromJson(item));
      }
    }

    return result;
  }

  Future<DoctorReportSummary> getReports({
    required String startDate,
    required String endDate,
  }) async {
    final response = await _apiClient.dio.get(
      '/doctors/reports',
      queryParameters: {
        'startDate': startDate,
        'endDate': endDate,
      },
    );
    final data = ApiResponseParser.readMap(response.data);
    return DoctorReportSummary.fromJson(data);
  }

  Future<DoctorReportAnalytics> getReportAnalytics({
    required String startDate,
    required String endDate,
    required DoctorReportGranularity granularity,
  }) async {
    final response = await _apiClient.dio.get(
      '/doctors/reports/analytics',
      queryParameters: {
        'startDate': startDate,
        'endDate': endDate,
        'granularity': granularity.apiValue,
      },
    );
    final data = ApiResponseParser.readMap(response.data);
    return DoctorReportAnalytics.fromJson(data);
  }

  Future<DoctorReportComparison> getReportComparison({
    required String startDate,
    required String endDate,
  }) async {
    final response = await _apiClient.dio.get(
      '/doctors/reports/comparison',
      queryParameters: {
        'startDate': startDate,
        'endDate': endDate,
      },
    );
    final data = ApiResponseParser.readMap(response.data);
    return DoctorReportComparison.fromJson(data);
  }

  Future<DoctorReportYearlyBreakdown> getYearlyBreakdown({
    required int year,
  }) async {
    final response = await _apiClient.dio.get(
      '/doctors/reports/yearly',
      queryParameters: {
        'year': year.toString(),
      },
    );
    final data = ApiResponseParser.readMap(response.data);
    return DoctorReportYearlyBreakdown.fromJson(data);
  }

  Future<Uint8List> exportReportPdf({
    required String startDate,
    required String endDate,
  }) async {
    final response = await _apiClient.dio.get<List<int>>(
      '/doctors/reports/export',
      queryParameters: {
        'startDate': startDate,
        'endDate': endDate,
        'format': 'pdf',
      },
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw ApiException('PDF export is empty.');
    }
    return Uint8List.fromList(bytes);
  }

  Future<String> exportReportCsv({
    required String startDate,
    required String endDate,
  }) async {
    final response = await _apiClient.dio.get<List<int>>(
      '/doctors/reports/export',
      queryParameters: {
        'startDate': startDate,
        'endDate': endDate,
        'format': 'csv',
      },
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw ApiException('CSV export is empty.');
    }
    return String.fromCharCodes(bytes);
  }
}

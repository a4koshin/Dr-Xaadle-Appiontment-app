import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

import '../services/api_exception.dart';

String getProviderErrorMessage(Object error) {
  if (error is ApiException) {
    return error.message;
  }
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final errors = data['errors'];
      if (errors is List && errors.isNotEmpty) {
        final first = errors.first;
        if (first is Map<String, dynamic>) {
          final fieldMessage = first['message'];
          if (fieldMessage is String && fieldMessage.isNotEmpty) {
            return fieldMessage;
          }
        }
      }
      final message = data['message'];
      if (message is String && message.isNotEmpty) {
        return message;
      }
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return 'Connection timed out. Please try again.';
    }
    if (error.type == DioExceptionType.connectionError) {
      return 'Unable to reach the server. Check your connection.';
    }
  }
  if (error is PlatformException) {
    final message = error.message;
    if (message != null && message.isNotEmpty) {
      return message;
    }
    return error.code;
  }
  return 'Something went wrong. Please try again.';
}

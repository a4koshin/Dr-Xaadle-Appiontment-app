import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

import '../services/api_exception.dart';
import '../widgets/app_user_error.dart';

/// Raw API/network text for UI layers that run [resolveAppUserError] themselves.
String getProviderErrorRaw(Object error) {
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
    return error.message ?? 'Something went wrong. Please try again.';
  }
  if (error is PlatformException) {
    final message = error.message;
    return (message != null && message.isNotEmpty) ? message : error.code;
  }
  return 'Something went wrong. Please try again.';
}

String getProviderErrorMessage(Object error) {
  return friendlyErrorMessage(getProviderErrorRaw(error));
}

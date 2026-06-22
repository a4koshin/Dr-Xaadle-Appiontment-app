import 'package:flutter/services.dart';

import '../services/api_exception.dart';

String getProviderErrorMessage(Object error) {
  if (error is ApiException) {
    return error.message;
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

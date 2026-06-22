import 'api_exception.dart';

/// Reads the backend JSON shape: { success, message, data }.
class ApiResponseParser {
  static dynamic readData(dynamic responseBody) {
    if (responseBody is! Map<String, dynamic>) {
      throw ApiException('Invalid server response.');
    }

    final success = responseBody['success'];
    if (success != true) {
      final message = responseBody['message'];
      if (message is String && message.isNotEmpty) {
        throw ApiException(message);
      }
      throw ApiException('Request failed.');
    }

    return responseBody['data'];
  }

  static List<dynamic> readList(dynamic responseBody) {
    final data = readData(responseBody);
    if (data is List) {
      return data;
    }
    throw ApiException('Expected a list from server.');
  }

  static Map<String, dynamic> readMap(dynamic responseBody) {
    final data = readData(responseBody);
    if (data is Map<String, dynamic>) {
      return data;
    }
    throw ApiException('Expected an object from server.');
  }

  static String readMessage(dynamic responseBody) {
    if (responseBody is! Map<String, dynamic>) {
      throw ApiException('Invalid server response.');
    }

    final success = responseBody['success'];
    if (success != true) {
      final message = responseBody['message'];
      if (message is String && message.isNotEmpty) {
        throw ApiException(message);
      }
      throw ApiException('Request failed.');
    }

    final message = responseBody['message'];
    if (message is String) {
      return message;
    }
    return 'Success';
  }
}

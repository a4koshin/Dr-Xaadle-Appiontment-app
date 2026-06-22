import 'package:dio/dio.dart';

import '../config/app_config.dart';
import 'api_response_parser.dart';
import 'token_storage_service.dart';

/// Sets up Dio, attaches the token, and refreshes on 401.
class ApiClient {
  ApiClient({required TokenStorageService tokenStorage})
      : _tokenStorage = tokenStorage {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _refreshDio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.getAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final statusCode = error.response?.statusCode;
          final path = error.requestOptions.path;

          if (statusCode != 401) {
            handler.next(error);
            return;
          }

          if (path.contains('/auth/refresh')) {
            handler.next(error);
            return;
          }

          if (path.contains('/auth/login')) {
            handler.next(error);
            return;
          }

          if (path.contains('/auth/register')) {
            handler.next(error);
            return;
          }

          final refreshed = await _refreshAccessToken();
          if (!refreshed) {
            await _tokenStorage.clearSession();
            handler.next(error);
            return;
          }

          final newToken = await _tokenStorage.getAccessToken();
          final requestOptions = error.requestOptions;
          requestOptions.headers['Authorization'] = 'Bearer $newToken';

          try {
            final response = await _dio.fetch(requestOptions);
            handler.resolve(response);
          } catch (retryError) {
            if (retryError is DioException) {
              handler.next(retryError);
            } else {
              handler.next(error);
            }
          }
        },
      ),
    );
  }

  late final Dio _dio;
  late final Dio _refreshDio;
  final TokenStorageService _tokenStorage;

  bool _isRefreshing = false;

  Dio get dio => _dio;

  Future<bool> _refreshAccessToken() async {
    if (_isRefreshing) {
      return false;
    }

    _isRefreshing = true;

    try {
      final refreshToken = await _tokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        return false;
      }

      final response = await _refreshDio.post(
        '/auth/refresh',
        data: {
          'refreshToken': refreshToken,
        },
      );

      final data = ApiResponseParser.readMap(response.data);
      final newAccessToken = data['accessToken'] as String;
      final newRefreshToken = data['refreshToken'] as String;

      await _tokenStorage.saveTokens(
        accessToken: newAccessToken,
        refreshToken: newRefreshToken,
      );

      return true;
    } catch (_) {
      return false;
    } finally {
      _isRefreshing = false;
    }
  }
}

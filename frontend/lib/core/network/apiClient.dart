import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response;
import '../constants/appConstants.dart';
import '../storage/appStorage.dart';
import '../../app/theme/appColors.dart';
import '../../app/routes/appRoutes.dart';

class ApiClient {
  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  // Separate instance used only for token refresh — avoids interceptor loops
  static final Dio _refreshDio = Dio(
    BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  static bool _isRefreshing = false;

  static void init() {
    dio.interceptors.clear();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await AppStorage.getToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException error, ErrorInterceptorHandler handler) async {
          // Connectivity errors
          if (error.type == DioExceptionType.connectionError ||
              error.type == DioExceptionType.connectionTimeout ||
              error.type == DioExceptionType.receiveTimeout) {
            Get.snackbar(
              'Cannot Reach Server',
              'Unable to connect to ${AppConstants.baseUrl}. '
              'Start the backend: cd backend && npm run dev',
              snackPosition: SnackPosition.TOP,
              backgroundColor: AppColors.error,
              colorText: AppColors.white,
              duration: const Duration(seconds: 5),
            );
            return handler.next(error);
          }

          // 401 — attempt token refresh, but only once per request
          final isRetry = error.requestOptions.headers['x-retry'] == true;
          if (error.response?.statusCode == 401 && !isRetry && !_isRefreshing) {
            final storedRefreshToken = await AppStorage.getRefreshToken();
            if (storedRefreshToken == null) {
              _redirectToLogin();
              return handler.next(error);
            }

            _isRefreshing = true;
            try {
              final refreshResponse = await _refreshDio.post(
                '/auth/refresh',
                data: {'refreshToken': storedRefreshToken},
              );

              final data = refreshResponse.data['data'];
              final newAccessToken = data['accessToken'] as String;
              final newRefreshToken = data['refreshToken'] as String;

              await AppStorage.saveToken(newAccessToken);
              await AppStorage.saveRefreshToken(newRefreshToken);

              // Retry the original request with the new token
              final retryOptions = error.requestOptions;
              retryOptions.headers['Authorization'] = 'Bearer $newAccessToken';
              retryOptions.headers['x-retry'] = true;

              final retryResponse = await dio.fetch(retryOptions);
              return handler.resolve(retryResponse);
            } catch (_) {
              _redirectToLogin();
              return handler.next(error);
            } finally {
              _isRefreshing = false;
            }
          }

          return handler.next(error);
        },
      ),
    );
  }

  static Future<void> _redirectToLogin() async {
    await AppStorage.clearAll();
    Get.offAllNamed(AppRoutes.login);
  }
}

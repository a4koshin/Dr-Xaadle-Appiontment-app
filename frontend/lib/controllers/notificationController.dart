import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../data/repositories/notificationRepository.dart';
import '../data/models/notificationModel.dart';

class NotificationController extends GetxController {
  final NotificationRepository _repository = NotificationRepository();

  final isLoading = false.obs;
  final errorMessage = ''.obs;

  final notifications = <NotificationModel>[].obs;
  final unreadCount = 0.obs;

  @override
  void onInit() {
    super.onInit();
    fetchNotifications();
  }

  Future<void> fetchNotifications() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.getNotifications();
      final list = res['data'] as List<dynamic>;
      notifications.value = list
          .map((e) => NotificationModel.fromJson(e))
          .toList();

      unreadCount.value = notifications.where((n) => !n.isRead).length;
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> markAllRead() async {
    try {
      await _repository.markAllRead();
      notifications.value = notifications
          .map(
            (n) => NotificationModel(
              id: n.id,
              userId: n.userId,
              appointmentId: n.appointmentId,
              title: n.title,
              body: n.body,
              isRead: true,
              createdAt: n.createdAt,
            ),
          )
          .toList();
      unreadCount.value = 0;
    } catch (e) {
      errorMessage.value = _parseError(e);
    }
  }

  String _parseError(dynamic e) {
    try {
      if (e is DioException) {
        if (e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout) {
          return 'Cannot reach the server. Check your network connection.';
        }
        final data = e.response?.data;
        if (data is Map && data['message'] != null) {
          return data['message'].toString();
        }
      }
      return 'Something went wrong.';
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }
}

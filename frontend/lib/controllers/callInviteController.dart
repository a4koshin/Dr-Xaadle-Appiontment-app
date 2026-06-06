import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app/routes/appRoutes.dart';
import '../app/theme/appColors.dart';
import '../core/network/socketClient.dart';
import '../core/services/pushNotificationService.dart';
import '../core/services/callRingtoneService.dart';
import '../screens/shared/incomingCallPage.dart';
import 'authController.dart';
import 'callController.dart';

/// Orchestrates the full call invitation flow over Socket.IO.
///
/// Doctor: initiateCall → [CallingPage] → call-accepted → [DoctorCallPage]
/// Patient: incoming-call → [IncomingCallPage] → acceptCall → [PatientCallPage]
class CallInviteController extends GetxController with WidgetsBindingObserver {
  // ── Incoming call (patient) ──────────────────────────────────────────
  final hasIncomingCall = false.obs;
  final incomingAppointmentId = RxnString();
  final incomingDoctorName = ''.obs;
  final incomingAppointmentTime = ''.obs;
  final incomingCallerId = RxnString();
  final isIncomingCallPageVisible = false.obs;

  // ── Outgoing call (doctor) ───────────────────────────────────────────
  final isWaitingForAccept = false.obs;
  final isCallingPageVisible = false.obs;
  final waitingAppointmentId = RxnString();
  final waitingPatientId = RxnString();
  final waitingPatientName = ''.obs;

  /// Fired when patient accepts — doctor [DoctorCallPage] listens to join Agora.
  final triggerJoinAppointmentId = RxnString();

  String? _activeAppointmentId;
  String? _activeOtherUserId;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _registerSocketListeners();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        hasIncomingCall.value &&
        !isIncomingCallPageVisible.value &&
        _isPatient) {
      _presentIncomingCallPage();
    }
  }

  // ── Socket registration ────────────────────────────────────────────────

  void _registerSocketListeners() {
    SocketClient.instance.on('incoming-call', _onIncomingCall);
    SocketClient.instance.on('call-accepted', _onCallAccepted);
    SocketClient.instance.on('call-rejected', _onCallRejected);
    SocketClient.instance.on('call-cancelled', _onCallCancelled);
    SocketClient.instance.on('call-ended', _onCallEnded);
  }

  bool get _isPatient =>
      Get.isRegistered<AuthController>()
          ? Get.find<AuthController>().user.value?.isDoctor != true
          : true;

  // ── Doctor actions ─────────────────────────────────────────────────────

  static const String patientCannotStartCallMessage =
      'You can not start call just wait for your appointment time';

  void showPatientCannotStartCallSnackbar() {
    Get.snackbar(
      'Cannot Start Call',
      patientCannotStartCallMessage,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.dark,
      colorText: AppColors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: const Duration(seconds: 3),
    );
  }

  bool canPatientJoinCall(String appointmentId) =>
      _activeAppointmentId == appointmentId;

  void initiateCall({
    required String appointmentId,
    required String patientId,
    required String doctorName,
    required String patientName,
    String? appointmentTime,
  }) {
    if (_isPatient) {
      showPatientCannotStartCallSnackbar();
      return;
    }

    final doctorId = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>().user.value?.id
        : null;

    if (doctorId == null) {
      debugPrint('[CallInvite] cannot initiate — doctor not logged in');
      return;
    }

    if (!SocketClient.instance.isConnected) {
      debugPrint('[CallInvite] socket not connected — reconnecting');
      SocketClient.instance.connect(doctorId);
    }

    SocketClient.instance.emit('initiate-call', {
      'appointmentId': appointmentId,
      'patientId': patientId,
      'doctorId': doctorId,
      'doctorName': doctorName,
      if (appointmentTime != null) 'appointmentTime': appointmentTime,
    });

    isWaitingForAccept.value = true;
    waitingAppointmentId.value = appointmentId;
    waitingPatientId.value = patientId;
    waitingPatientName.value = patientName;

    Get.toNamed(
      AppRoutes.calling,
      arguments: {
        'appointmentId': appointmentId,
        'patientId': patientId,
        'patientName': patientName,
      },
    );
  }

  void cancelOutgoingCall() {
    final appointmentId = waitingAppointmentId.value;
    final patientId = waitingPatientId.value;

    if (appointmentId != null && patientId != null) {
      SocketClient.instance.emit('cancel-call', {
        'appointmentId': appointmentId,
        'patientId': patientId,
      });
    }

    _clearOutgoingState();
  }

  // ── Patient actions ────────────────────────────────────────────────────

  void acceptCall() {
    final appointmentId = incomingAppointmentId.value;
    final doctorId = incomingCallerId.value;
    if (appointmentId == null || doctorId == null) return;

    _stopIncomingCallAlert();

    SocketClient.instance.emit('accept-call', {
      'appointmentId': appointmentId,
      'doctorId': doctorId,
    });

    _setActiveCall(appointmentId: appointmentId, otherUserId: doctorId);
    hasIncomingCall.value = false;
    _clearIncomingFields();
    _dismissIncomingCallPage();

    Get.offNamed(AppRoutes.patientCall, arguments: appointmentId);
  }

  void rejectCall() {
    final appointmentId = incomingAppointmentId.value;
    final doctorId = incomingCallerId.value;

    _stopIncomingCallAlert();

    if (appointmentId != null && doctorId != null) {
      SocketClient.instance.emit('reject-call', {
        'appointmentId': appointmentId,
        'doctorId': doctorId,
      });
    }

    hasIncomingCall.value = false;
    isIncomingCallPageVisible.value = false;
    _clearIncomingFields();

    if (Get.isDialogOpen == true || Get.isBottomSheetOpen == true) {
      Get.back();
    }

    Get.until(
      (route) =>
          route.isFirst || route.settings.name == AppRoutes.patientHome,
    );
  }

  // ── Shared actions ─────────────────────────────────────────────────────

  void endCall({
    required String appointmentId,
    required String otherUserId,
  }) {
    SocketClient.instance.emit('end-call', {
      'appointmentId': appointmentId,
      'otherUserId': otherUserId,
    });

    _activeAppointmentId = null;
    _activeOtherUserId = null;
  }

  String? get activeAppointmentId => _activeAppointmentId;

  String? get activeOtherUserId => _activeOtherUserId;

  void notifyCallEndedIfNeeded() {
    final appointmentId = _activeAppointmentId;
    final otherUserId = _activeOtherUserId;
    if (appointmentId != null && otherUserId != null) {
      SocketClient.instance.emit('end-call', {
        'appointmentId': appointmentId,
        'otherUserId': otherUserId,
      });
    }
    _activeAppointmentId = null;
    _activeOtherUserId = null;
  }

  void setActiveCall({
    required String appointmentId,
    required String otherUserId,
  }) {
    _setActiveCall(appointmentId: appointmentId, otherUserId: otherUserId);
  }

  void clearJoinTrigger() {
    triggerJoinAppointmentId.value = null;
  }

  // ── Socket handlers ────────────────────────────────────────────────────

  void _onIncomingCall(dynamic data) {
    debugPrint('[CallInvite] incoming-call: $data');

    final map = _asMap(data);
    if (map == null) return;

    handleIncomingCallPayload(map);
  }

  /// Called from socket events or FCM when the doctor initiates a call.
  void handleIncomingCallPayload(Map<String, dynamic> map) {
    final appointmentId = map['appointmentId']?.toString();
    if (appointmentId == null || appointmentId.isEmpty) return;

    if (!_isPatient) return;

    if (hasIncomingCall.value &&
        incomingAppointmentId.value == appointmentId) {
      return;
    }

    incomingAppointmentId.value = appointmentId;
    incomingDoctorName.value = map['doctorName']?.toString() ?? 'Doctor';
    incomingAppointmentTime.value = map['appointmentTime']?.toString() ?? '';
    incomingCallerId.value =
        map['callerId']?.toString() ?? map['doctorId']?.toString();
    hasIncomingCall.value = true;

    _alertIncomingCall();
  }

  Future<void> _alertIncomingCall() async {
    final title = 'Incoming Call';
    final body = '${incomingDoctorName.value} is calling you';
    final payload = {
      'type': 'incoming_call',
      'appointmentId': incomingAppointmentId.value,
      'doctorName': incomingDoctorName.value,
      'appointmentTime': incomingAppointmentTime.value,
      'callerId': incomingCallerId.value,
      'title': title,
      'body': body,
    };

    await PushNotificationService.showIncomingCall(
      title: title,
      body: body,
      payload: payload,
    );

    await CallRingtoneService.play(looping: true);
    _presentIncomingCallPage();
  }

  Future<void> _stopIncomingCallAlert() async {
    await CallRingtoneService.stop();
    await PushNotificationService.cancelIncomingCallNotification();
  }

  void _onCallAccepted(dynamic data) {
    debugPrint('[CallInvite] call-accepted: $data');

    final map = _asMap(data);
    if (map == null) return;

    final appointmentId = map['appointmentId']?.toString();
    if (appointmentId == null) return;

    final patientId =
        map['patientId']?.toString() ?? waitingPatientId.value;
    if (patientId != null) {
      _setActiveCall(appointmentId: appointmentId, otherUserId: patientId);
    }

    _clearOutgoingState();
    triggerJoinAppointmentId.value = appointmentId;

    _navigateDoctorToCallPage(appointmentId, patientId);
  }

  void _onCallRejected(dynamic data) {
    debugPrint('[CallInvite] call-rejected: $data');

    _clearOutgoingState();
    _dismissCallingPage();

    Get.snackbar(
      'Call Declined',
      'Patient declined the call',
      snackPosition: SnackPosition.TOP,
      backgroundColor: AppColors.error,
      colorText: AppColors.white,
      duration: const Duration(seconds: 4),
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
    );
  }

  void _onCallCancelled(dynamic data) {
    debugPrint('[CallInvite] call-cancelled: $data');

    hasIncomingCall.value = false;
    _clearIncomingFields();
    _stopIncomingCallAlert();
    _dismissIncomingCallPage();
  }

  void _onCallEnded(dynamic data) {
    debugPrint('[CallInvite] call-ended: $data');

    _clearOutgoingState();
    hasIncomingCall.value = false;
    _clearIncomingFields();
    _stopIncomingCallAlert();
    _dismissIncomingCallPage();
    _dismissCallingPage();
    _activeAppointmentId = null;
    _activeOtherUserId = null;

    if (Get.isRegistered<CallController>()) {
      final callCtrl = Get.find<CallController>();
      if (callCtrl.isJoined.value) {
        callCtrl.leaveChannel(notifyRemote: false);
      }
    }

    if (Get.currentRoute == AppRoutes.patientCall) {
      Get.offAllNamed(AppRoutes.patientHome);
    } else if (Get.currentRoute == AppRoutes.doctorCall) {
      Get.offAllNamed(AppRoutes.doctorHome);
    } else if (_isOnCallRoute) {
      Get.back();
    }
  }

  // ── Navigation helpers ─────────────────────────────────────────────────

  void _presentIncomingCallPage() {
    if (isIncomingCallPageVisible.value || !hasIncomingCall.value) return;

    WidgetsBinding.instance.ensureVisualUpdate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!hasIncomingCall.value || isIncomingCallPageVisible.value) return;
      Get.to(
        () => const IncomingCallPage(),
        fullscreenDialog: true,
        preventDuplicates: true,
      );
    });
  }

  void _navigateDoctorToCallPage(String appointmentId, String? patientId) {
    final args = {
      'appointmentId': appointmentId,
      'patientId': patientId ?? waitingPatientId.value,
    };

    if (isCallingPageVisible.value || Get.currentRoute == AppRoutes.calling) {
      Get.offNamed(AppRoutes.doctorCall, arguments: args);
      return;
    }

    if (Get.currentRoute != AppRoutes.doctorCall) {
      Get.toNamed(AppRoutes.doctorCall, arguments: args);
    }
  }

  void _dismissIncomingCallPage() {
    isIncomingCallPageVisible.value = false;

    if (Get.isDialogOpen == true || Get.isBottomSheetOpen == true) {
      Get.back();
      return;
    }

    if (Get.key.currentState?.canPop() ?? false) {
      Get.back();
    }
  }

  void _dismissCallingPage() {
    if (isCallingPageVisible.value && Get.currentRoute == AppRoutes.calling) {
      Get.back();
    }
  }

  bool get _isOnCallRoute =>
      Get.currentRoute == AppRoutes.doctorCall ||
      Get.currentRoute == AppRoutes.patientCall ||
      Get.currentRoute == AppRoutes.calling;

  // ── State helpers ──────────────────────────────────────────────────────

  void _setActiveCall({
    required String appointmentId,
    required String otherUserId,
  }) {
    _activeAppointmentId = appointmentId;
    _activeOtherUserId = otherUserId;
  }

  void _clearOutgoingState() {
    isWaitingForAccept.value = false;
    waitingAppointmentId.value = null;
    waitingPatientId.value = null;
    waitingPatientName.value = '';
  }

  void _clearIncomingFields() {
    incomingAppointmentId.value = null;
    incomingDoctorName.value = '';
    incomingAppointmentTime.value = '';
    incomingCallerId.value = null;
  }

  Map<String, dynamic>? _asMap(dynamic data) {
    if (data is Map) {
      return data.map((k, v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  String? get currentUserId =>
      Get.isRegistered<AuthController>()
          ? Get.find<AuthController>().user.value?.id
          : null;
}

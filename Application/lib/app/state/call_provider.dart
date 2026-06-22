import 'package:flutter/material.dart';

import '../services/call_service.dart';
import 'call_status.dart';
import 'provider_error_helper.dart';

/// Holds video call state and Agora channel info.
class CallProvider extends ChangeNotifier {
  CallProvider({required this.callService});

  final CallService callService;

  CallStatus callStatus = CallStatus.idle;
  String? appointmentId;

  String? agoraAppId;
  String? agoraChannel;
  String? agoraToken;
  int agoraUid = 0;

  bool isLoading = false;
  String? errorMessage;

  void setIncomingCall({
    required String appointmentIdValue,
    required String channel,
  }) {
    appointmentId = appointmentIdValue;
    agoraChannel = channel;
    callStatus = CallStatus.incoming;
    errorMessage = null;
    notifyListeners();
  }

  void clearCall() {
    callStatus = CallStatus.idle;
    appointmentId = null;
    agoraAppId = null;
    agoraChannel = null;
    agoraToken = null;
    agoraUid = 0;
    errorMessage = null;
    notifyListeners();
  }

  Future<bool> startCall(String appointmentIdValue) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final data = await callService.getCallToken(appointmentIdValue);

      appointmentId = appointmentIdValue;
      agoraAppId = data['appId'] as String?;
      agoraChannel = data['channel'] as String?;
      agoraToken = data['token'] as String?;

      final uid = data['uid'];
      if (uid is int) {
        agoraUid = uid;
      } else if (uid is num) {
        agoraUid = uid.toInt();
      }

      callStatus = CallStatus.active;
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> endCall() async {
    if (appointmentId == null) {
      errorMessage = 'No active call.';
      notifyListeners();
      return false;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await callService.endCall(appointmentId!);
      callStatus = CallStatus.ended;
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }
}

import 'package:flutter/material.dart';

import '../models/incoming_call_model.dart';
import '../services/call_service.dart';
import '../services/socket_service.dart';
import 'call_status.dart';
import 'provider_error_helper.dart';

/// Holds video call state, Agora channel info, and socket signaling.
class CallProvider extends ChangeNotifier {
  CallProvider({
    required this.callService,
    required this.socketService,
  }) {
    _wireSocketHandlers();
  }

  final CallService callService;
  final SocketService socketService;

  CallStatus callStatus = CallStatus.idle;
  String? appointmentId;
  String? otherUserId;

  IncomingCallModel? incomingCall;

  String? outgoingAppointmentId;
  String? outgoingPatientId;

  String? agoraAppId;
  String? agoraChannel;
  String? agoraToken;
  int agoraUid = 0;

  bool isLoading = false;
  String? errorMessage;

  bool get hasIncomingCall =>
      callStatus == CallStatus.incoming && incomingCall != null;

  bool get isOutgoing => callStatus == CallStatus.outgoing;

  void connectSocket(String userId) {
    socketService.connect(userId);
  }

  void disconnectSocket() {
    socketService.disconnect();
    _clearSignalingState();
    notifyListeners();
  }

  void _wireSocketHandlers() {
    socketService.onIncomingCall = (data) {
      final call = IncomingCallModel.fromSocket(data);
      if (call.appointmentId.isEmpty) {
        return;
      }

      incomingCall = call;
      appointmentId = call.appointmentId;
      callStatus = CallStatus.incoming;
      errorMessage = null;
      notifyListeners();
    };

    socketService.onCallAccepted = (data) {
      final acceptedAppointmentId = data['appointmentId'] as String?;
      if (acceptedAppointmentId == null) {
        return;
      }

      if (outgoingAppointmentId == acceptedAppointmentId) {
        appointmentId = acceptedAppointmentId;
        otherUserId = data['patientId'] as String?;
        callStatus = CallStatus.active;
        outgoingAppointmentId = null;
        outgoingPatientId = null;
        errorMessage = null;
        notifyListeners();
      }
    };

    socketService.onCallRejected = (data) {
      final rejectedId = data['appointmentId'] as String?;
      if (rejectedId != null && rejectedId == outgoingAppointmentId) {
        errorMessage = 'Patient declined the call.';
        _clearOutgoing();
        notifyListeners();
      }
    };

    socketService.onCallCancelled = (data) {
      final cancelledId = data['appointmentId'] as String?;
      if (cancelledId != null &&
          cancelledId == incomingCall?.appointmentId) {
        _clearIncoming();
        notifyListeners();
      }
    };

    socketService.onCallEnded = (data) {
      final endedId = data['appointmentId'] as String?;
      if (endedId == null) {
        return;
      }

      if (endedId == appointmentId || endedId == incomingCall?.appointmentId) {
        callStatus = CallStatus.ended;
        _clearSignalingState();
        notifyListeners();
      }
    };

    socketService.onCallError = (data) {
      final failedId = data['appointmentId'] as String?;
      if (failedId != null && failedId == outgoingAppointmentId) {
        errorMessage = data['message'] as String? ?? 'Could not start the call.';
        _clearOutgoing();
        notifyListeners();
      }
    };
  }

  void initiateOutgoingCall({
    required String appointmentIdValue,
    required String patientId,
    required String doctorName,
    required String appointmentTime,
  }) {
    outgoingAppointmentId = appointmentIdValue;
    outgoingPatientId = patientId;
    otherUserId = patientId;
    appointmentId = appointmentIdValue;
    callStatus = CallStatus.outgoing;
    errorMessage = null;

    socketService.emit('initiate-call', {
      'appointmentId': appointmentIdValue,
      'patientId': patientId,
      'doctorName': doctorName,
      'appointmentTime': appointmentTime,
    });

    notifyListeners();
  }

  void cancelOutgoingCall() {
    if (outgoingAppointmentId == null || outgoingPatientId == null) {
      _clearOutgoing();
      notifyListeners();
      return;
    }

    socketService.emit('cancel-call', {
      'appointmentId': outgoingAppointmentId,
      'patientId': outgoingPatientId,
    });

    _clearOutgoing();
    notifyListeners();
  }

  void acceptIncomingCall() {
    final call = incomingCall;
    if (call == null) {
      return;
    }

    otherUserId = call.callerId;
    appointmentId = call.appointmentId;
    incomingCall = null;
    callStatus = CallStatus.active;
    errorMessage = null;

    socketService.emit('accept-call', {
      'appointmentId': call.appointmentId,
      'doctorId': call.callerId,
    });

    notifyListeners();
  }

  void rejectIncomingCall() {
    final call = incomingCall;
    if (call == null) {
      return;
    }

    socketService.emit('reject-call', {
      'appointmentId': call.appointmentId,
      'doctorId': call.callerId,
    });

    _clearIncoming();
    notifyListeners();
  }

  void notifyRemoteCallEnded() {
    if (appointmentId == null || otherUserId == null) {
      return;
    }

    socketService.emit('end-call', {
      'appointmentId': appointmentId,
      'otherUserId': otherUserId,
    });
  }

  void clearCall() {
    callStatus = CallStatus.idle;
    appointmentId = null;
    otherUserId = null;
    agoraAppId = null;
    agoraChannel = null;
    agoraToken = null;
    agoraUid = 0;
    errorMessage = null;
    incomingCall = null;
    outgoingAppointmentId = null;
    outgoingPatientId = null;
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

      if (callStatus != CallStatus.active) {
        callStatus = CallStatus.active;
      }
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
      notifyRemoteCallEnded();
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

  void _clearIncoming() {
    incomingCall = null;
    if (callStatus == CallStatus.incoming) {
      callStatus = CallStatus.idle;
      appointmentId = null;
      otherUserId = null;
    }
  }

  void _clearOutgoing() {
    outgoingAppointmentId = null;
    outgoingPatientId = null;
    if (callStatus == CallStatus.outgoing) {
      callStatus = CallStatus.idle;
      appointmentId = null;
      otherUserId = null;
    }
  }

  void _clearSignalingState() {
    incomingCall = null;
    outgoingAppointmentId = null;
    outgoingPatientId = null;
    if (callStatus != CallStatus.ended) {
      callStatus = CallStatus.idle;
    }
  }
}

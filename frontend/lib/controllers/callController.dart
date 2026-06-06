import 'package:get/get.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';
import '../data/repositories/callRepository.dart';
import 'callInviteController.dart';

class CallController extends GetxController {
  final CallRepository _repository = CallRepository();

  final isLoading = false.obs;
  final isJoined = false.obs;
  final isPreviewReady = false.obs;
  final isMuted = false.obs;
  final isVideoOff = false.obs;
  final isSpeakerOn = true.obs;
  final errorMessage = ''.obs;

  final localUid = 0.obs;
  final remoteUid = Rxn<int>();
  final channelName = ''.obs;
  final token = ''.obs;
  final appId = ''.obs;

  RtcEngine? engine;

  Future<void> fetchTokenAndJoin(String appointmentId) async {
    isLoading.value = true;
    errorMessage.value = '';

    // Reset all state from any previous session
    remoteUid.value = null;
    isJoined.value = false;
    isPreviewReady.value = false;
    isMuted.value = false;
    isVideoOff.value = false;

    // Release any engine left over from an interrupted previous session
    if (engine != null) {
      await engine!.leaveChannel();
      await engine!.release();
      engine = null;
    }

    try {
      // Request camera + mic — on iOS this shows the system dialog only when
      // NSCameraUsageDescription / NSMicrophoneUsageDescription are in Info.plist
      final cameraStatus = await Permission.camera.request();
      final micStatus = await Permission.microphone.request();

      if (cameraStatus.isPermanentlyDenied || micStatus.isPermanentlyDenied) {
        errorMessage.value =
            'Camera or microphone access is blocked. Please enable it in Settings.';
        isLoading.value = false;
        await openAppSettings();
        return;
      }

      if (!cameraStatus.isGranted || !micStatus.isGranted) {
        errorMessage.value =
            'Camera and microphone permissions are required for video calls.';
        isLoading.value = false;
        return;
      }

      final res = await _repository.getCallToken(appointmentId);
      final data = res['data'];

      appId.value = data['appId'];
      channelName.value = data['channel'];
      token.value = data['token'];
      localUid.value = data['uid'];

      await _initAgora();
      await _joinChannel();
    } catch (e) {
      errorMessage.value = _parseError(e);
      isLoading.value = false;
      // Clean up engine if init failed mid-way
      if (engine != null) {
        await engine!.release();
        engine = null;
      }
    }
  }

  Future<void> _initAgora() async {
    engine = createAgoraRtcEngine();

    await engine!.initialize(
      RtcEngineContext(
        appId: appId.value,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ),
    );

    engine!.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          Future.microtask(() async {
            isJoined.value = true;
            isLoading.value = false;

            // Route audio to speaker — MUST be after join on iOS
            await engine?.setEnableSpeakerphone(true);

            // On iOS, AgoraVideoView (UIKitView) must exist in the widget tree
            // BEFORE startPreview() is called, otherwise the camera opens but has
            // no surface to bind to and the preview never renders.
            // isLoading=false above triggers Flutter to rebuild and insert the
            // AgoraVideoView into the tree. We wait one frame + a small buffer
            // so the native UIKitView finishes initialising before we start capture.
            await Future.delayed(const Duration(milliseconds: 400));
            await engine?.startPreview();
            isPreviewReady.value = true;
          });
        },
        onUserJoined: (connection, uid, elapsed) {
          Future.microtask(() => remoteUid.value = uid);
        },
        onUserOffline: (connection, uid, reason) {
          Future.microtask(() => remoteUid.value = null);
        },
        onLeaveChannel: (connection, stats) {
          Future.microtask(() {
            isJoined.value = false;
            remoteUid.value = null;
          });
        },
        onError: (err, msg) {
          Future.microtask(() => errorMessage.value = msg);
        },
      ),
    );

    // Enable audio and video modules
    await engine!.enableAudio();
    await engine!.enableVideo();

    // Both sides must be broadcaster to send AND receive streams
    await engine!.setClientRole(role: ClientRoleType.clientRoleBroadcaster);

    // Configure audio for voice/video calls
    await engine!.setAudioProfile(
      profile: AudioProfileType.audioProfileSpeechStandard,
      scenario: AudioScenarioType.audioScenarioChatroom,
    );

    await engine!.enableLocalVideo(true);
    await engine!.enableLocalAudio(true);
    // startPreview() is intentionally NOT called here — it is called inside
    // onJoinChannelSuccess after the AgoraVideoView is rendered (iOS fix).
  }

  Future<void> _joinChannel() async {
    await engine!.joinChannel(
      token: token.value,
      channelId: channelName.value,
      uid: localUid.value,
      options: const ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileCommunication,
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
      ),
    );
  }

  Future<void> toggleMute() async {
    isMuted.value = !isMuted.value;
    await engine?.muteLocalAudioStream(isMuted.value);
  }

  Future<void> toggleVideo() async {
    isVideoOff.value = !isVideoOff.value;
    await engine?.muteLocalVideoStream(isVideoOff.value);
  }

  Future<void> toggleSpeaker() async {
    isSpeakerOn.value = !isSpeakerOn.value;
    await engine?.setEnableSpeakerphone(isSpeakerOn.value);
  }

  Future<void> leaveChannel({bool notifyRemote = true}) async {
    await engine?.leaveChannel();
    await engine?.release();
    engine = null;
    isJoined.value = false;
    isPreviewReady.value = false;
    remoteUid.value = null;

    if (notifyRemote && Get.isRegistered<CallInviteController>()) {
      Get.find<CallInviteController>().notifyCallEndedIfNeeded();
    }

    if (Get.isDialogOpen ?? false) Get.back();
    if (Get.currentRoute == '/doctor/call' ||
        Get.currentRoute == '/patient/call') {
      Get.back();
    }
  }

  @override
  void onClose() {
    engine?.leaveChannel();
    engine?.release();
    super.onClose();
  }

  String _parseError(dynamic e) {
    try {
      return e.response?.data['message'] ?? 'Something went wrong.';
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }
}

import 'package:get/get.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import '../data/repositories/callRepository.dart';

class CallController extends GetxController {
  final CallRepository _repository = CallRepository();

  final isLoading = false.obs;
  final isJoined = false.obs;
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

    try {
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
    } finally {
      isLoading.value = false;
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
          isJoined.value = true;
        },
        onUserJoined: (connection, uid, elapsed) {
          remoteUid.value = uid;
        },
        onUserOffline: (connection, uid, reason) {
          remoteUid.value = null;
        },
        onLeaveChannel: (connection, stats) {
          isJoined.value = false;
          remoteUid.value = null;
        },
        onError: (err, msg) {
          errorMessage.value = msg;
        },
      ),
    );

    await engine!.enableVideo();
    await engine!.startPreview();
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

  Future<void> leaveChannel() async {
    await engine?.leaveChannel();
    await engine?.release();
    engine = null;
    isJoined.value = false;
    remoteUid.value = null;
    Get.back();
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

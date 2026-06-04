import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import '../../controllers/callController.dart';
import '../../controllers/chatController.dart';
import '../../controllers/authController.dart';
import '../../app/routes/appRoutes.dart';
import '../../app/theme/appColors.dart';
import '../../widgets/callChatPanel.dart';

class DoctorCallPage extends StatefulWidget {
  const DoctorCallPage({super.key});

  @override
  State<DoctorCallPage> createState() => _DoctorCallPageState();
}

class _DoctorCallPageState extends State<DoctorCallPage> {
  final CallController _callController = Get.find<CallController>();
  final ChatController _chatController = Get.find<ChatController>();
  final AuthController _authController = Get.find<AuthController>();
  final String? appointmentId = Get.arguments as String?;

  @override
  void initState() {
    super.initState();
    if (appointmentId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _callController.fetchTokenAndJoin(appointmentId!);
        final userId = _authController.user.value?.id;
        if (userId != null) {
          _chatController.connect(appointmentId!, userId);
        }
      });
    }
  }

  @override
  void dispose() {
    _chatController.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dark,
      body: Obx(() {
        if (_callController.isLoading.value) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: 16),
                Text(
                  'Connecting...',
                  style: TextStyle(color: AppColors.white, fontSize: 16),
                ),
              ],
            ),
          );
        }

        return Stack(
          children: [
            // Remote video — patient
            _buildRemoteVideo(),

            // Local video preview — doctor
            _buildLocalVideo(),

            // Top bar
            _buildTopBar(),

            // Bottom controls
            _buildControls(),

            const CallChatPanel(),
          ],
        );
      }),
    );
  }

  Widget _buildRemoteVideo() {
    return Obx(() {
      if (_callController.remoteUid.value != null) {
        return SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: AgoraVideoView(
            controller: VideoViewController.remote(
              rtcEngine: _callController.engine!,
              canvas: VideoCanvas(uid: _callController.remoteUid.value!),
              connection: RtcConnection(
                channelId: _callController.channelName.value,
              ),
            ),
          ),
        );
      }

      // Waiting for patient
      return Container(
        width: double.infinity,
        height: double.infinity,
        color: AppColors.dark,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_rounded,
                color: AppColors.primary,
                size: 44,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Waiting for patient...',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'The patient will join shortly',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.white.withOpacity(0.5),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildLocalVideo() {
    return Obx(() {
      if (!_callController.isPreviewReady.value ||
          _callController.isVideoOff.value) {
        return const SizedBox.shrink();
      }

      return Positioned(
        top: 100,
        right: 16,
        child: Container(
          width: 110,
          height: 155,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.primary.withOpacity(0.7),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AgoraVideoView(
              controller: VideoViewController(
                rtcEngine: _callController.engine!,
                canvas: const VideoCanvas(uid: 0),
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildTopBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => _showEndCallDialog(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_rounded,
                    color: AppColors.white,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Patient Call',
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                      ),
                    ),
                    Obx(
                      () => Text(
                        _callController.isJoined.value
                            ? 'Connected'
                            : 'Connecting...',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: _callController.isJoined.value
                              ? AppColors.success
                              : AppColors.white.withOpacity(0.6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildControls() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [AppColors.dark, AppColors.dark.withOpacity(0)],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Mute
                  Obx(
                    () => _buildControlButton(
                      icon: _callController.isMuted.value
                          ? Icons.mic_off_rounded
                          : Icons.mic_rounded,
                      label: _callController.isMuted.value ? 'Unmute' : 'Mute',
                      onTap: _callController.toggleMute,
                      isActive: _callController.isMuted.value,
                    ),
                  ),

                  // End call
                  GestureDetector(
                    onTap: () => _showEndCallDialog(),
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.call_end_rounded,
                        color: AppColors.white,
                        size: 28,
                      ),
                    ),
                  ),

                  // Chat
                  Obx(
                    () => _buildControlButton(
                      icon: Icons.chat_bubble_outline_rounded,
                      label: 'Chat',
                      onTap: _chatController.togglePanel,
                      isActive: _chatController.isPanelOpen.value,
                    ),
                  ),

                  // Video toggle
                  Obx(
                    () => _buildControlButton(
                      icon: _callController.isVideoOff.value
                          ? Icons.videocam_off_rounded
                          : Icons.videocam_rounded,
                      label: _callController.isVideoOff.value
                          ? 'Start Video'
                          : 'Stop Video',
                      onTap: _callController.toggleVideo,
                      isActive: _callController.isVideoOff.value,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Write prescription button
              GestureDetector(
                onTap: () {
                  _callController.leaveChannel();
                  Get.offNamed(
                    AppRoutes.writePrescription,
                    arguments: appointmentId,
                  );
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.white.withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.edit_note_rounded,
                        color: AppColors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'End & Write Prescription',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.error.withOpacity(0.2)
                  : AppColors.white.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isActive ? AppColors.error : AppColors.white,
              size: 24,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: AppColors.white.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  void _showEndCallDialog() {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'End Call',
          style: GoogleFonts.spaceGrotesk(
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
        content: Text(
          'Are you sure you want to end the call?',
          style: GoogleFonts.inter(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              _callController.leaveChannel();
            },
            child: Text(
              'End Call',
              style: GoogleFonts.inter(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

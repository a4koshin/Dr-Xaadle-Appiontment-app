import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_responsive.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/user_role.dart';
import '../../models/chat_message_model.dart';
import '../../state/appointment_provider.dart';
import '../../state/audio_call_provider.dart';
import '../../state/auth_provider.dart';
import '../../state/chat_provider.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import '../../utils/avatar_url.dart';
import '../../utils/chat_presence_label.dart';
import 'patient_formatters.dart';
import 'widgets/doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ChatConversationScreen extends StatefulWidget {
  const ChatConversationScreen({super.key, required this.appointmentId});

  final String appointmentId;

  @override
  State<ChatConversationScreen> createState() => _ChatConversationScreenState();
}

class _ChatConversationScreenState extends State<ChatConversationScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  ChatProvider? _chatProvider;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _chatProvider ??= context.read<ChatProvider>();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        return;
      }
      _chatProvider ??= context.read<ChatProvider>();
      context.read<DoctorProvider>().loadProfile();
      final appointmentOk = await context
          .read<AppointmentProvider>()
          .loadAppointmentById(widget.appointmentId);
      if (!mounted) {
        return;
      }
      final chatOk = await _chatProvider!.openConversation(
        widget.appointmentId,
      );
      if (!mounted) {
        return;
      }
      if (!appointmentOk || !chatOk) {
        final message =
            _chatProvider!.errorMessage ??
            context.read<AppointmentProvider>().errorMessage ??
            'This conversation is no longer available.';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          AppRouter.goPatientChatTab(context);
        }
        return;
      }
      _scrollToBottom();
    });
  }

  @override
  void dispose() {
    // Do not use context.read in dispose — it can fail and leave the server
    // thinking this user is still viewing the thread (which suppresses FCM).
    _chatProvider?.closeConversation();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _headerName({
    required UserRole? role,
    required DoctorProvider doctorProvider,
    required AppointmentProvider appointmentProvider,
    required ChatProvider chatProvider,
  }) {
    if (role == UserRole.doctor) {
      final patientName = appointmentProvider
          .currentAppointment
          ?.patient
          ?.fullName
          .trim();
      if (patientName != null && patientName.isNotEmpty) {
        return patientName;
      }
      final conversation = chatProvider.conversationFor(widget.appointmentId);
      if (conversation != null && conversation.patientName.isNotEmpty) {
        return conversation.patientName;
      }
      return 'Patient';
    }

    final doctorName = doctorProvider.doctorUser?.fullName.trim();
    if (doctorName != null && doctorName.isNotEmpty) {
      return doctorName;
    }
    return 'Dr. Xaadle';
  }

  String? _headerAvatarUrl({
    required UserRole? role,
    required DoctorProvider doctorProvider,
    required AppointmentProvider appointmentProvider,
    required ChatProvider chatProvider,
  }) {
    if (role == UserRole.doctor) {
      return firstUploadedAvatar([
        appointmentProvider.currentAppointment?.patient?.avatarUrl,
        chatProvider.conversationFor(widget.appointmentId)?.patientAvatarUrl,
      ]);
    }

    return doctorAvatarUrl(doctorProvider);
  }

  void _sendMessage(ChatProvider chatProvider, String? currentUserId) {
    final text = _messageController.text.trim();
    if (text.isEmpty || currentUserId == null) {
      return;
    }

    chatProvider.sendMessage(text);
    _messageController.clear();
    _scrollToBottom();
  }

  String _formatTime(DateTime time) {
    final hour = time.hour > 12
        ? time.hour - 12
        : (time.hour == 0 ? 12 : time.hour);
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().userRole;
    final currentUserId = context.watch<AuthProvider>().currentUser?.id;
    final doctorProvider = context.watch<DoctorProvider>();
    final appointmentProvider = context.watch<AppointmentProvider>();
    final chatProvider = context.watch<ChatProvider>();
    final headerName = _headerName(
      role: role,
      doctorProvider: doctorProvider,
      appointmentProvider: appointmentProvider,
      chatProvider: chatProvider,
    );
    final headerAvatarUrl = _headerAvatarUrl(
      role: role,
      doctorProvider: doctorProvider,
      appointmentProvider: appointmentProvider,
      chatProvider: chatProvider,
    );

    final presenceLabel = chatProvider.isPeerTyping
        ? typingLabelForRole(chatProvider.typingRole)
        : formatChatPresence(
            online: chatProvider.peerOnline,
            lastSeen: chatProvider.peerLastSeen,
          );

    final appointment = appointmentProvider.currentAppointment;
    final allowAvCall =
        appointment != null && canPlaceAvCall(appointment);

    void showCallBlockedMessage() {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(avCallWindowEndedMessage)),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: _ChatAppBar(
        title: headerName,
        avatarUrl: headerAvatarUrl,
        presenceLabel: presenceLabel,
        isOnline: chatProvider.peerOnline,
        isTyping: chatProvider.isPeerTyping,
        callsEnabled: allowAvCall,
        onAudioCall: () {
          if (!allowAvCall) {
            showCallBlockedMessage();
            return;
          }
          context.read<AudioCallProvider>().startOutgoing(
            appointmentId: widget.appointmentId,
            peerDisplayName: headerName,
            peerAvatar: headerAvatarUrl,
          );
          AppRouter.goAudioCall(
            context,
            peerName: headerName,
            peerAvatarUrl: headerAvatarUrl,
          );
        },
        onVideoCall: () {
          if (!allowAvCall) {
            showCallBlockedMessage();
            return;
          }
          context.read<AudioCallProvider>().startOutgoing(
            appointmentId: widget.appointmentId,
            peerDisplayName: headerName,
            peerAvatar: headerAvatarUrl,
            type: 'video',
          );
          AppRouter.goVideoCall(
            context,
            peerName: headerName,
            peerAvatarUrl: headerAvatarUrl,
          );
        },
      ),
      body: Builder(
        builder: (context) {
          if (chatProvider.isLoading && chatProvider.messages.isEmpty) {
            return const AppLoadingSpinner(message: 'Loading messages...');
          }

          final messages = chatProvider.messages;

          return AppResponsive.constrainContent(
            child: Column(
            children: [
              if (!chatProvider.isSocketConnected)
                _ConnectionBanner(reconnecting: chatProvider.isReconnecting),
              if (chatProvider.errorMessage != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 0.h),
                  child: AppErrorBox(message: chatProvider.errorMessage!),
                ),
              Expanded(
                child: messages.isEmpty
                    ? Center(
                        child: Text(
                          'No messages yet. Say hello.',
                          style: AppTextStyles.bodySmall,
                        ),
                      )
                    : ListView(
                        controller: _scrollController,
                        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 16.h),
                        children: [
                          const Center(child: _TodayBadge()),
                          SizedBox(height: 20.h),
                          for (final message in messages) ...[
                            if (message.messageType == 'call')
                              _CallSystemBanner(text: message.message)
                            else
                              _MessageBubble(
                                text: message.message,
                                time: _formatTime(message.createdAt),
                                isOutgoing: message.senderId == currentUserId,
                                status: message.deliveryStatus,
                                onRetry:
                                    message.deliveryStatus ==
                                            ChatDeliveryStatus.failed &&
                                        message.clientMessageId != null
                                    ? () => chatProvider.retryMessage(
                                        message.clientMessageId!,
                                      )
                                    : null,
                              ),
                            SizedBox(height: 16.h),
                          ],
                        ],
                      ),
              ),
              _ChatInputBar(
                controller: _messageController,
                onChanged: chatProvider.onComposerChanged,
                onSend: () => _sendMessage(chatProvider, currentUserId),
              ),
            ],
          ),
          );
        },
      ),
    );
  }
}

class _ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ChatAppBar({
    required this.title,
    this.avatarUrl,
    required this.presenceLabel,
    required this.isOnline,
    required this.isTyping,
    required this.callsEnabled,
    required this.onAudioCall,
    required this.onVideoCall,
  });

  final String title;
  final String? avatarUrl;
  final String presenceLabel;
  final bool isOnline;
  final bool isTyping;
  final bool callsEnabled;
  final VoidCallback onAudioCall;
  final VoidCallback onVideoCall;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(AppIconly.arrowBack, color: AppColors.secondary),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          DoctorAvatar(
            name: title,
            imageUrl: avatarUrl,
            size: 40.sp,
            showOnline: isOnline,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.secondary,
                    fontSize: 15.sp,
                  ),
                ),
                SizedBox(height: 2.h),
                Row(
                  children: [
                    Container(
                      width: 6.w,
                      height: 6.h,
                      decoration: BoxDecoration(
                        color: isTyping || isOnline
                            ? AppColors.primary
                            : AppColors.textMuted,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 5.w),
                    Flexible(
                      child: Text(
                        presenceLabel,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: isTyping || isOnline
                              ? AppColors.primary
                              : AppColors.textMuted,
                          fontSize: 12.sp,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        _HeaderActionButton(
          icon: AppIconly.phone,
          backgroundColor: callsEnabled
              ? AppColors.primaryLight
              : AppColors.fieldFill,
          iconColor:
              callsEnabled ? AppColors.primaryDark : AppColors.textMuted,
          onPressed: onAudioCall,
        ),
        SizedBox(width: 8.w),
        _HeaderActionButton(
          icon: AppIconly.video,
          backgroundColor: callsEnabled
              ? AppColors.primaryLight
              : AppColors.fieldFill,
          iconColor:
              callsEnabled ? AppColors.primaryDark : AppColors.textMuted,
          onPressed: onVideoCall,
        ),
        SizedBox(width: 12.w),
      ],
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    required this.onPressed,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(12.r),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12.r),
        child: SizedBox(
          width: 40.w,
          height: 40.h,
          child: Icon(icon, color: iconColor, size: 20.sp),
        ),
      ),
    );
  }
}

class _TodayBadge extends StatelessWidget {
  const _TodayBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        'Today',
        style: AppTextStyles.caption.copyWith(
          color: AppColors.textSecondary,
          fontSize: 12.sp,
        ),
      ),
    );
  }
}

class _ConnectionBanner extends StatelessWidget {
  const _ConnectionBanner({required this.reconnecting});

  final bool reconnecting;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.warningLight,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: Text(
        reconnecting ? 'Reconnecting to chat...' : 'Connecting to chat...',
        textAlign: TextAlign.center,
        style: AppTextStyles.caption.copyWith(
          color: AppColors.warning,
          fontSize: 12.sp,
        ),
      ),
    );
  }
}

class _CallSystemBanner extends StatelessWidget {
  const _CallSystemBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 4.h),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: AppColors.fieldFill,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              text.toLowerCase().contains('video')
                  ? AppIconly.video
                  : AppIconly.phone,
              size: 14.sp,
              color: AppColors.textSecondary,
            ),
            SizedBox(width: 8.w),
            Flexible(
              child: Text(
                text,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 12.sp,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.text,
    required this.time,
    required this.isOutgoing,
    required this.status,
    this.onRetry,
  });

  final String text;
  final String time;
  final bool isOutgoing;
  final ChatDeliveryStatus status;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final alignment = isOutgoing ? Alignment.centerRight : Alignment.centerLeft;

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: AppResponsive.bubbleMaxWidth(context),
        ),
        child: Column(
          crossAxisAlignment: isOutgoing
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: isOutgoing ? AppColors.primary : AppColors.primaryLight,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16.r),
                  topRight: Radius.circular(16.r),
                  bottomLeft: Radius.circular(isOutgoing ? 16 : 4),
                  bottomRight: Radius.circular(isOutgoing ? 4 : 16),
                ),
              ),
              child: Text(
                text,
                style: AppTextStyles.body.copyWith(
                  color: isOutgoing
                      ? AppColors.textOnPrimary
                      : AppColors.secondary,
                  fontSize: 14.sp,
                  height: 1.45,
                ),
              ),
            ),
            SizedBox(height: 4.h),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  time,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 11.sp,
                  ),
                ),
                if (isOutgoing) ...[
                  SizedBox(width: 4.w),
                  GestureDetector(
                    onTap: onRetry,
                    child: Icon(
                      _statusIcon(status),
                      size: 14.sp,
                      color: status == ChatDeliveryStatus.failed
                          ? AppColors.error
                          : status == ChatDeliveryStatus.read
                          ? AppColors.primary
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _statusIcon(ChatDeliveryStatus status) {
    switch (status) {
      case ChatDeliveryStatus.sending:
        return Icons.access_time;
      case ChatDeliveryStatus.sent:
        return Icons.check;
      case ChatDeliveryStatus.delivered:
        return Icons.done_all;
      case ChatDeliveryStatus.read:
        return Icons.done_all;
      case ChatDeliveryStatus.failed:
        return Icons.error_outline;
    }
  }
}

class _ChatInputBar extends StatelessWidget {
  const _ChatInputBar({
    required this.controller,
    required this.onSend,
    required this.onChanged,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: EdgeInsets.fromLTRB(
        16.w,
        10.h,
        16.w,
        10 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Row(
        children: [
          SizedBox(width: 10.w),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              onChanged: onChanged,
              style: AppTextStyles.body.copyWith(
                color: AppColors.secondary,
                fontSize: 14.sp,
              ),
              decoration: InputDecoration(
                hintText: 'Type a message...',
                hintStyle: AppTextStyles.body.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 14.sp,
                ),
                filled: true,
                fillColor: AppColors.fieldFill,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16.w,
                  vertical: 12.h,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24.r),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24.r),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(width: 10.w),
          Material(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(12.r),
            child: InkWell(
              onTap: onSend,
              borderRadius: BorderRadius.circular(12.r),
              child: SizedBox(
                width: 40.w,
                height: 40.h,
                child: Icon(
                  Icons.send_rounded,
                  color: AppColors.primary,
                  size: 20.sp,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

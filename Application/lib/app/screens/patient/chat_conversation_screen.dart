import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/user_role.dart';
import '../../state/appointment_provider.dart';
import '../../state/auth_provider.dart';
import '../../state/chat_provider.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import 'widgets/doctor_avatar.dart';

class ChatConversationScreen extends StatefulWidget {
  const ChatConversationScreen({
    super.key,
    required this.appointmentId,
  });

  final String appointmentId;

  @override
  State<ChatConversationScreen> createState() => _ChatConversationScreenState();
}

class _ChatConversationScreenState extends State<ChatConversationScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      context.read<DoctorProvider>().loadProfile();
      context
          .read<AppointmentProvider>()
          .loadAppointmentById(widget.appointmentId);
      await context.read<ChatProvider>().openConversation(widget.appointmentId);
      _scrollToBottom();
    });
  }

  @override
  void dispose() {
    context.read<ChatProvider>().closeConversation();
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
      final patientName =
          appointmentProvider.currentAppointment?.patient?.fullName.trim();
      if (patientName != null && patientName.isNotEmpty) {
        return patientName;
      }
      final conversation =
          chatProvider.conversationFor(widget.appointmentId);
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
    final hour =
        time.hour > 12 ? time.hour - 12 : (time.hour == 0 ? 12 : time.hour);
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

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: _ChatAppBar(
        title: headerName,
        avatarUrl: role == UserRole.doctor
            ? null
            : doctorProvider.doctorUser?.doctorProfile?.avatarUrl,
        onVideoCall: () {
          AppRouter.goCall(context, widget.appointmentId);
        },
      ),
      body: Builder(
        builder: (context) {
          if (chatProvider.isLoading && chatProvider.messages.isEmpty) {
            return const AppLoadingSpinner(message: 'Loading messages...');
          }

          final messages = chatProvider.messages;

          return Column(
            children: [
              if (chatProvider.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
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
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                        children: [
                          const Center(child: _TodayBadge()),
                          const SizedBox(height: 20),
                          for (final message in messages) ...[
                            _MessageBubble(
                              text: message.message,
                              time: _formatTime(message.createdAt),
                              isOutgoing: message.senderId == currentUserId,
                            ),
                            const SizedBox(height: 16),
                          ],
                        ],
                      ),
              ),
              _ChatInputBar(
                controller: _messageController,
                onSend: () => _sendMessage(chatProvider, currentUserId),
              ),
            ],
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
    required this.onVideoCall,
  });

  final String title;
  final String? avatarUrl;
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
        icon: const Icon(
          AppIconly.arrowBack,
          color: AppColors.secondary,
        ),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          DoctorAvatar(
            name: title,
            imageUrl: avatarUrl,
            size: 40,
            showOnline: true,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.secondary,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Online',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primary,
                        fontSize: 12,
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
          icon: AppIconly.video,
          backgroundColor: AppColors.primaryLight,
          iconColor: AppColors.primaryDark,
          onPressed: onVideoCall,
        ),
        const SizedBox(width: 12),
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
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: iconColor, size: 20),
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Today',
        style: AppTextStyles.caption.copyWith(
          color: AppColors.textSecondary,
          fontSize: 12,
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
  });

  final String text;
  final String time;
  final bool isOutgoing;

  @override
  Widget build(BuildContext context) {
    final alignment =
        isOutgoing ? Alignment.centerRight : Alignment.centerLeft;

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Column(
          crossAxisAlignment:
              isOutgoing ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isOutgoing ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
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
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              time,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatInputBar extends StatelessWidget {
  const _ChatInputBar({
    required this.controller,
    required this.onSend,
  });

  final TextEditingController controller;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        10 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Row(
        children: [
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              style: AppTextStyles.body.copyWith(
                color: AppColors.secondary,
                fontSize: 14,
              ),
              decoration: InputDecoration(
                hintText: 'Type a message...',
                hintStyle: AppTextStyles.body.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 14,
                ),
                filled: true,
                fillColor: AppColors.surfaceVariant,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onSend,
              borderRadius: BorderRadius.circular(12),
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  Icons.send_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/appointment_model.dart';
import '../../models/enums/user_role.dart';
import '../../state/appointment_provider.dart';
import '../../state/auth_provider.dart';
import '../../state/chat_provider.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import 'patient_formatters.dart';
import 'widgets/chat_avatar.dart';
import 'widgets/doctor_avatar.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    await Future.wait([
      context.read<DoctorProvider>().loadProfile(),
      context.read<AppointmentProvider>().loadMyAppointments(),
      context.read<ChatProvider>().loadConversations(),
    ]);
  }

  String _formatTime(DateTime? time) {
    if (time == null) {
      return '';
    }
    final hour =
        time.hour > 12 ? time.hour - 12 : (time.hour == 0 ? 12 : time.hour);
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String _doctorName(DoctorProvider doctorProvider) {
    final name = doctorProvider.doctorUser?.fullName.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
    return 'Dr. Xaadle';
  }

  String _conversationTitle({
    required UserRole? role,
    required String doctorName,
    required String patientName,
  }) {
    if (role == UserRole.doctor) {
      return patientName;
    }
    return doctorName;
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().userRole;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: Consumer3<ChatProvider, DoctorProvider, AppointmentProvider>(
            builder: (
              context,
              chatProvider,
              doctorProvider,
              appointmentProvider,
              child,
            ) {
              final isLoading = chatProvider.isLoading &&
                  appointmentProvider.isLoading &&
                  chatProvider.conversations.isEmpty &&
                  appointmentProvider.appointments.isEmpty;

              if (isLoading) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 120),
                    AppLoadingSpinner(message: 'Loading messages...'),
                  ],
                );
              }

              final doctorName = _doctorName(doctorProvider);
              final doctorPhoto =
                  doctorProvider.doctorUser?.doctorProfile?.avatarUrl;
              final conversations = mergeChatConversations(
                fromApi: chatProvider.conversations,
                appointments: appointmentProvider.appointments,
              );
              final pendingAppointment = role == UserRole.patient
                  ? pendingChatAppointment(appointmentProvider.appointments)
                  : null;

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                children: [
                  Text(
                    'Messages',
                    style: AppTextStyles.heading2.copyWith(
                      color: AppColors.secondary,
                      fontSize: 22,
                    ),
                  ),
                  if (chatProvider.errorMessage != null) ...[
                    const SizedBox(height: 16),
                    AppErrorBox(message: chatProvider.errorMessage!),
                  ],
                  const SizedBox(height: 20),
                  if (conversations.isEmpty && pendingAppointment == null)
                    Text(
                      'No active chats yet. Book a visit and message your doctor once the appointment is approved.',
                      style: AppTextStyles.bodySmall,
                    )
                  else ...[
                    if (pendingAppointment != null)
                      _PendingChatCard(
                        doctorName: doctorName,
                        doctorAvatarUrl: doctorPhoto,
                        appointment: pendingAppointment,
                        onViewAppointment: () => AppRouter.goAppointment(
                          context,
                          pendingAppointment.id,
                        ),
                      ),
                    if (pendingAppointment != null && conversations.isNotEmpty)
                      const SizedBox(height: 12),
                    for (final conversation in conversations) ...[
                      _ConversationTile(
                        title: _conversationTitle(
                          role: role,
                          doctorName: doctorName,
                          patientName: conversation.patientName,
                        ),
                        imageUrl: role == UserRole.doctor ? null : doctorPhoto,
                        initials: chatInitialsFromName(
                          role == UserRole.doctor
                              ? conversation.patientName
                              : doctorName,
                        ),
                        preview: conversation.lastMessage ??
                            'Tap to message your doctor',
                        time: _formatTime(
                          conversation.lastMessageAt ?? conversation.scheduledAt,
                        ),
                        onTap: () => AppRouter.goChatConversation(
                          context,
                          conversation.appointmentId,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                  const SizedBox(height: 4),
                  _PrivacyBanner(
                    contactName: role == UserRole.doctor
                        ? 'your patients'
                        : doctorName,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PendingChatCard extends StatelessWidget {
  const _PendingChatCard({
    required this.doctorName,
    this.doctorAvatarUrl,
    required this.appointment,
    required this.onViewAppointment,
  });

  final String doctorName;
  final String? doctorAvatarUrl;
  final AppointmentModel appointment;
  final VoidCallback onViewAppointment;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DoctorAvatar(
                name: doctorName,
                imageUrl: doctorAvatarUrl,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctorName,
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.secondary,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatAppointmentDateTime(appointment.scheduledAt),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Your visit is awaiting approval. You can message $doctorName once the appointment is approved.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onViewAppointment,
            child: Text(
              'View appointment',
              style: AppTextStyles.label.copyWith(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.title,
    required this.initials,
    this.imageUrl,
    required this.preview,
    required this.time,
    required this.onTap,
  });

  final String title;
  final String initials;
  final String? imageUrl;
  final String preview;
  final String time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ChatAvatar(
                name: title,
                initials: initials,
                imageUrl: imageUrl,
                size: 48,
                showOnline: false,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: AppTextStyles.label.copyWith(
                              color: AppColors.secondary,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (time.isNotEmpty)
                          Text(
                            time,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 13,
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
}

class _PrivacyBanner extends StatelessWidget {
  const _PrivacyBanner({required this.contactName});

  final String contactName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            AppIconly.shield,
            color: AppColors.primaryDark,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.primaryDark,
                  height: 1.45,
                  fontSize: 13,
                ),
                children: [
                  TextSpan(
                    text:
                        'Messages with $contactName are private. For emergencies, call ',
                  ),
                  TextSpan(
                    text: '999',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primary,
                      fontSize: 13,
                    ),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

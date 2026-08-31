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
import 'patient_formatters.dart';
import 'widgets/chat_avatar.dart';
import 'widgets/doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
    final hour = time.hour > 12
        ? time.hour - 12
        : (time.hour == 0 ? 12 : time.hour);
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
            builder:
                (
                  context,
                  chatProvider,
                  doctorProvider,
                  appointmentProvider,
                  child,
                ) {
                  final isLoading =
                      chatProvider.isLoading &&
                      appointmentProvider.isLoading &&
                      chatProvider.conversations.isEmpty &&
                      appointmentProvider.appointments.isEmpty;

                  if (isLoading) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(height: 120.h),
                        AppLoadingSpinner(message: 'Loading messages...'),
                      ],
                    );
                  }

                  final doctorName = _doctorName(doctorProvider);
                  final doctorPhoto = doctorAvatarUrl(doctorProvider);
                  final conversations = mergeChatConversations(
                    fromApi: chatProvider.conversations,
                    appointments: appointmentProvider.appointments,
                  );

                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 120.h),
                    children: [
                      Text(
                        'Messages',
                        style: AppTextStyles.heading2.copyWith(
                          color: AppColors.secondary,
                          fontSize: 22.sp,
                        ),
                      ),
                      if (chatProvider.errorMessage != null) ...[
                        SizedBox(height: 16.h),
                        AppErrorBox(message: chatProvider.errorMessage!),
                      ],
                      SizedBox(height: 20.h),
                      if (conversations.isEmpty)
                        Text(
                          'No chats yet. Book a visit to start messaging your doctor anytime — messaging is free.',
                          style: AppTextStyles.bodySmall,
                        )
                      else ...[
                        for (final conversation in conversations) ...[
                          _ConversationTile(
                            title: _conversationTitle(
                              role: role,
                              doctorName: doctorName,
                              patientName: conversation.patientName,
                            ),
                            imageUrl: role == UserRole.doctor
                                ? conversation.patientAvatarUrl
                                : doctorPhoto,
                            initials: chatInitialsFromName(
                              role == UserRole.doctor
                                  ? conversation.patientName
                                  : doctorName,
                            ),
                            preview:
                                conversation.lastMessage ??
                                'Tap to message anytime — free',
                            time: _formatTime(
                              conversation.lastMessageAt ??
                                  conversation.scheduledAt,
                            ),
                            unreadCount: conversation.unreadCount,
                            onTap: () => AppRouter.goChatConversation(
                              context,
                              conversation.appointmentId,
                            ),
                          ),
                          SizedBox(height: 12.h),
                        ],
                      ],
                      SizedBox(height: 4.h),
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

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.title,
    required this.initials,
    this.imageUrl,
    required this.preview,
    required this.time,
    required this.onTap,
    this.unreadCount = 0,
  });

  final String title;
  final String initials;
  final String? imageUrl;
  final String preview;
  final String time;
  final VoidCallback onTap;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14.r),
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ChatAvatar(
                name: title,
                initials: initials,
                imageUrl: imageUrl,
                size: 48.sp,
                showOnline: false,
              ),
              SizedBox(width: 12.w),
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
                              fontSize: 15.sp,
                              fontWeight: unreadCount > 0
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (time.isNotEmpty)
                          Text(
                            time,
                            style: AppTextStyles.caption.copyWith(
                              color: unreadCount > 0
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                              fontSize: 11.sp,
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: 4.h),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            preview,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: unreadCount > 0
                                  ? AppColors.secondary
                                  : AppColors.textMuted,
                              fontSize: 13.sp,
                            ),
                          ),
                        ),
                        if (unreadCount > 0) ...[
                          SizedBox(width: 8.w),
                          Container(
                            constraints: BoxConstraints(minWidth: 20.w),
                            padding: EdgeInsets.symmetric(
                              horizontal: 6.w,
                              vertical: 2.h,
                            ),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              unreadCount > 9 ? '9+' : '$unreadCount',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.textOnPrimary,
                                fontSize: 10.sp,
                              ),
                            ),
                          ),
                        ],
                      ],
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
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIconly.shield, color: AppColors.primaryDark, size: 20.sp),
          SizedBox(width: 10.w),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.primaryDark,
                  height: 1.45,
                  fontSize: 13.sp,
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
                      fontSize: 13.sp,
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

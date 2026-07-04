import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../state/notification_preferences_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';

class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  State<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends State<NotificationPreferencesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationPreferencesProvider>().loadPreferences();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Notification preferences')),
      body: Consumer<NotificationPreferencesProvider>(
        builder: (context, provider, child) {
          final preferences = provider.preferences;

          if (provider.isLoading && preferences == null) {
            return const AppLoadingSpinner(
              message: 'Loading preferences...',
            );
          }

          if (preferences == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  provider.errorMessage ?? 'Could not load preferences.',
                  style: AppTextStyles.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (provider.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: AppErrorBox(message: provider.errorMessage!),
                ),
              _CategorySection(
                title: 'Appointment Reminders',
                subtitle: 'Upcoming visits, reschedules, and cancellations',
                smsValue: preferences.appointmentRemindersSms,
                pushValue: preferences.appointmentRemindersPush,
                emailValue: preferences.appointmentRemindersEmail,
                smsKey: 'appointmentRemindersSms',
                pushKey: 'appointmentRemindersPush',
                emailKey: 'appointmentRemindersEmail',
                provider: provider,
              ),
              const SizedBox(height: 20),
              _CategorySection(
                title: 'Prescription Updates',
                subtitle: 'New prescriptions and renewal responses',
                smsValue: preferences.prescriptionUpdatesSms,
                pushValue: preferences.prescriptionUpdatesPush,
                emailValue: preferences.prescriptionUpdatesEmail,
                smsKey: 'prescriptionUpdatesSms',
                pushKey: 'prescriptionUpdatesPush',
                emailKey: 'prescriptionUpdatesEmail',
                provider: provider,
              ),
              const SizedBox(height: 20),
              _CategorySection(
                title: 'Marketing Messages',
                subtitle: 'Promotions, tips, and announcements',
                smsValue: preferences.marketingMessagesSms,
                pushValue: preferences.marketingMessagesPush,
                emailValue: preferences.marketingMessagesEmail,
                smsKey: 'marketingMessagesSms',
                pushKey: 'marketingMessagesPush',
                emailKey: 'marketingMessagesEmail',
                provider: provider,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.title,
    required this.subtitle,
    required this.smsValue,
    required this.pushValue,
    required this.emailValue,
    required this.smsKey,
    required this.pushKey,
    required this.emailKey,
    required this.provider,
  });

  final String title;
  final String subtitle;
  final bool smsValue;
  final bool pushValue;
  final bool emailValue;
  final String smsKey;
  final String pushKey;
  final String emailKey;
  final NotificationPreferencesProvider provider;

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
          Text(
            title,
            style: AppTextStyles.label.copyWith(color: AppColors.secondary),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          _ChannelToggleRow(
            label: 'SMS',
            value: smsValue,
            onChanged: (value) => provider.setPreference(smsKey, value),
          ),
          const Divider(height: 1, color: AppColors.border),
          _ChannelToggleRow(
            label: 'Push',
            value: pushValue,
            onChanged: (value) => provider.setPreference(pushKey, value),
          ),
          const Divider(height: 1, color: AppColors.border),
          _ChannelToggleRow(
            label: 'Email',
            value: emailValue,
            onChanged: (value) => provider.setPreference(emailKey, value),
          ),
        ],
      ),
    );
  }
}

class _ChannelToggleRow extends StatelessWidget {
  const _ChannelToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label, style: AppTextStyles.bodySmall),
        ),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }
}

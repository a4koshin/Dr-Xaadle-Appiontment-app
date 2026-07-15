import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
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
            children: [
              if (provider.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: AppErrorBox(message: provider.errorMessage!),
                ),
              _SectionHeader(
                icon: AppIconly.calendar,
                title: 'Appointment Reminders',
                subtitle: 'Upcoming visits, reschedules, and cancellations',
              ),
              _ChannelToggleRow(
                icon: AppIconly.message,
                label: 'SMS',
                value: preferences.appointmentRemindersSms,
                onChanged: (value) =>
                    provider.setPreference('appointmentRemindersSms', value),
                showDivider: true,
              ),
              _ChannelToggleRow(
                icon: AppIconly.notification,
                label: 'Push',
                value: preferences.appointmentRemindersPush,
                onChanged: (value) =>
                    provider.setPreference('appointmentRemindersPush', value),
                showDivider: true,
              ),
              _ChannelToggleRow(
                icon: AppIconly.info,
                label: 'Email',
                value: preferences.appointmentRemindersEmail,
                onChanged: (value) =>
                    provider.setPreference('appointmentRemindersEmail', value),
              ),
              const _SectionDivider(),
              _SectionHeader(
                icon: AppIconly.prescription,
                title: 'Prescription Updates',
                subtitle: 'New prescriptions and renewal responses',
              ),
              _ChannelToggleRow(
                icon: AppIconly.message,
                label: 'SMS',
                value: preferences.prescriptionUpdatesSms,
                onChanged: (value) =>
                    provider.setPreference('prescriptionUpdatesSms', value),
                showDivider: true,
              ),
              _ChannelToggleRow(
                icon: AppIconly.notification,
                label: 'Push',
                value: preferences.prescriptionUpdatesPush,
                onChanged: (value) =>
                    provider.setPreference('prescriptionUpdatesPush', value),
                showDivider: true,
              ),
              _ChannelToggleRow(
                icon: AppIconly.info,
                label: 'Email',
                value: preferences.prescriptionUpdatesEmail,
                onChanged: (value) =>
                    provider.setPreference('prescriptionUpdatesEmail', value),
              ),
              const _SectionDivider(),
              _SectionHeader(
                icon: AppIconly.star,
                title: 'Marketing Messages',
                subtitle: 'Promotions, tips, and announcements',
              ),
              _ChannelToggleRow(
                icon: AppIconly.message,
                label: 'SMS',
                value: preferences.marketingMessagesSms,
                onChanged: (value) =>
                    provider.setPreference('marketingMessagesSms', value),
                showDivider: true,
              ),
              _ChannelToggleRow(
                icon: AppIconly.notification,
                label: 'Push',
                value: preferences.marketingMessagesPush,
                onChanged: (value) =>
                    provider.setPreference('marketingMessagesPush', value),
                showDivider: true,
              ),
              _ChannelToggleRow(
                icon: AppIconly.info,
                label: 'Email',
                value: preferences.marketingMessagesEmail,
                onChanged: (value) =>
                    provider.setPreference('marketingMessagesEmail', value),
              ),
              const SizedBox(height: 32),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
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
                Text(
                  subtitle,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      color: AppColors.divider,
    );
  }
}

class _ChannelToggleRow extends StatelessWidget {
  const _ChannelToggleRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    this.showDivider = false,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.textMuted),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
              ),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
        if (showDivider)
          const Padding(
            padding: EdgeInsets.only(left: 50),
            child: Divider(
              height: 1,
              thickness: 1,
              color: AppColors.divider,
            ),
          ),
      ],
    );
  }
}

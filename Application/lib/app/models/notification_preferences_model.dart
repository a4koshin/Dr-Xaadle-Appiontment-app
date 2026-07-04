class NotificationPreferencesModel {
  const NotificationPreferencesModel({
    required this.appointmentRemindersSms,
    required this.appointmentRemindersPush,
    required this.appointmentRemindersEmail,
    required this.prescriptionUpdatesSms,
    required this.prescriptionUpdatesPush,
    required this.prescriptionUpdatesEmail,
    required this.marketingMessagesSms,
    required this.marketingMessagesPush,
    required this.marketingMessagesEmail,
  });

  final bool appointmentRemindersSms;
  final bool appointmentRemindersPush;
  final bool appointmentRemindersEmail;
  final bool prescriptionUpdatesSms;
  final bool prescriptionUpdatesPush;
  final bool prescriptionUpdatesEmail;
  final bool marketingMessagesSms;
  final bool marketingMessagesPush;
  final bool marketingMessagesEmail;

  factory NotificationPreferencesModel.fromJson(Map<String, dynamic> json) {
    bool flag(String key) => json[key] == true;

    return NotificationPreferencesModel(
      appointmentRemindersSms: flag('appointmentRemindersSms'),
      appointmentRemindersPush: flag('appointmentRemindersPush'),
      appointmentRemindersEmail: flag('appointmentRemindersEmail'),
      prescriptionUpdatesSms: flag('prescriptionUpdatesSms'),
      prescriptionUpdatesPush: flag('prescriptionUpdatesPush'),
      prescriptionUpdatesEmail: flag('prescriptionUpdatesEmail'),
      marketingMessagesSms: flag('marketingMessagesSms'),
      marketingMessagesPush: flag('marketingMessagesPush'),
      marketingMessagesEmail: flag('marketingMessagesEmail'),
    );
  }

  NotificationPreferencesModel copyWith({
    bool? appointmentRemindersSms,
    bool? appointmentRemindersPush,
    bool? appointmentRemindersEmail,
    bool? prescriptionUpdatesSms,
    bool? prescriptionUpdatesPush,
    bool? prescriptionUpdatesEmail,
    bool? marketingMessagesSms,
    bool? marketingMessagesPush,
    bool? marketingMessagesEmail,
  }) {
    return NotificationPreferencesModel(
      appointmentRemindersSms:
          appointmentRemindersSms ?? this.appointmentRemindersSms,
      appointmentRemindersPush:
          appointmentRemindersPush ?? this.appointmentRemindersPush,
      appointmentRemindersEmail:
          appointmentRemindersEmail ?? this.appointmentRemindersEmail,
      prescriptionUpdatesSms:
          prescriptionUpdatesSms ?? this.prescriptionUpdatesSms,
      prescriptionUpdatesPush:
          prescriptionUpdatesPush ?? this.prescriptionUpdatesPush,
      prescriptionUpdatesEmail:
          prescriptionUpdatesEmail ?? this.prescriptionUpdatesEmail,
      marketingMessagesSms: marketingMessagesSms ?? this.marketingMessagesSms,
      marketingMessagesPush:
          marketingMessagesPush ?? this.marketingMessagesPush,
      marketingMessagesEmail:
          marketingMessagesEmail ?? this.marketingMessagesEmail,
    );
  }
}

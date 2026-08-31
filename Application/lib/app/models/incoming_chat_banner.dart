class IncomingChatBanner {
  const IncomingChatBanner({
    required this.messageId,
    required this.appointmentId,
    required this.senderName,
    required this.preview,
  });

  final String messageId;
  final String appointmentId;
  final String senderName;
  final String preview;
}

const incomingChatBannerTitle = 'New message';

String incomingChatBannerSenderName({
  required bool fromDoctor,
  String? senderName,
  String? conversationPatientName,
}) {
  final named = senderName?.trim();
  if (named != null && named.isNotEmpty) {
    return named;
  }
  if (fromDoctor) {
    return 'Dr Xaadle';
  }
  final patient = conversationPatientName?.trim();
  if (patient != null && patient.isNotEmpty) {
    return patient;
  }
  return 'Chat';
}

String incomingChatBannerPreview(String message, {int maxChars = 80}) {
  final trimmed = message.trim();
  if (trimmed.length <= maxChars) {
    return trimmed;
  }
  return '${trimmed.substring(0, maxChars).trimRight()}…';
}

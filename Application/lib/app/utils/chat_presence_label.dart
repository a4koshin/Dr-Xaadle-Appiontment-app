String formatChatTime(DateTime time) {
  final local = time.toLocal();
  final hour = local.hour > 12
      ? local.hour - 12
      : (local.hour == 0 ? 12 : local.hour);
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $period';
}

/// Labels for the chat header: Online / Last seen recently / Last seen today at 10:30 AM.
String formatChatPresence({
  required bool online,
  DateTime? lastSeen,
  DateTime? now,
}) {
  if (online) {
    return 'Online';
  }
  if (lastSeen == null) {
    return 'Offline';
  }

  final current = (now ?? DateTime.now()).toLocal();
  final seen = lastSeen.toLocal();
  final elapsed = current.difference(seen);
  if (elapsed.inMinutes < 10) {
    return 'Last seen recently';
  }

  final time = formatChatTime(seen);
  final today = DateTime(current.year, current.month, current.day);
  final seenDay = DateTime(seen.year, seen.month, seen.day);
  if (seenDay == today) {
    return 'Last seen today at $time';
  }
  final yesterday = today.subtract(const Duration(days: 1));
  if (seenDay == yesterday) {
    return 'Last seen yesterday at $time';
  }
  return 'Last seen ${seen.month}/${seen.day} at $time';
}

String typingLabelForRole(String? role) {
  if (role == 'DOCTOR') {
    return 'Doctor is typing...';
  }
  return 'Patient is typing...';
}

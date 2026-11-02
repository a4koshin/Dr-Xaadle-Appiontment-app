import 'package:intl/intl.dart';

import '../../models/appointment_model.dart';
import '../../models/chat_conversation_model.dart';
import '../../models/enums/appointment_status.dart';
import '../../models/enums/payment_status.dart';

/// Shared date/time formatting for patient screens.
String formatAppointmentDateTime(DateTime dateTime) {
  return DateFormat('EEE, MMM d • HH:mm').format(dateTime);
}

String formatShortDate(DateTime dateTime) {
  return DateFormat('MMM d, yyyy').format(dateTime);
}

String formatSlotTime(String isoTime) {
  final dateTime = DateTime.parse(isoTime).toLocal();
  return DateFormat('HH:mm').format(dateTime);
}

String formatCountdown(int milliseconds) {
  if (milliseconds <= 0) {
    return 'Starting now';
  }

  final totalMinutes = milliseconds ~/ (1000 * 60);
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;

  if (hours > 0) {
    return '${hours}h ${minutes}m';
  }
  return '${minutes}m';
}

String toApiDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String formatGreetingDate(DateTime date) {
  return DateFormat('EEEE, MMM d').format(date);
}

String formatHeroDate(DateTime dateTime) {
  return DateFormat('EEEE, MMM d').format(dateTime.toLocal());
}

String formatHeroTime(DateTime dateTime) {
  return DateFormat('hh:mm a').format(dateTime.toLocal());
}

String formatSlotTimeAmPm(String isoTime) {
  final dateTime = DateTime.parse(isoTime).toLocal();
  return DateFormat('h:mm a').format(dateTime);
}

String formatMonthYearLabel(DateTime date) {
  return DateFormat('MMMM yyyy').format(date).toUpperCase();
}

String formatDateCarouselDay(DateTime date) {
  return DateFormat('EEE').format(date);
}

String formatDateCarouselSubLabel(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(date.year, date.month, date.day);

  if (target == today) {
    return 'Today';
  }
  if (target == today.add(const Duration(days: 1))) {
    return 'Tomorrow';
  }
  return DateFormat('MMM').format(date);
}

String formatCountdownLong(int? milliseconds) {
  if (milliseconds == null || milliseconds <= 0) {
    return 'Starting now';
  }

  final totalHours = milliseconds ~/ (1000 * 60 * 60);
  final days = totalHours ~/ 24;
  final hours = totalHours % 24;

  if (days > 0) {
    return '$days days $hours hrs';
  }
  if (hours > 0) {
    final minutes = (milliseconds ~/ (1000 * 60)) % 60;
    return '$hours hrs $minutes min';
  }

  return formatCountdown(milliseconds);
}

String formatCountdownShort(int? milliseconds) {
  if (milliseconds == null || milliseconds <= 0) {
    return 'now';
  }

  final totalMinutes = milliseconds ~/ (1000 * 60);
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;

  if (hours > 0 && minutes > 0) {
    return 'in ${hours}h ${minutes}m';
  }
  if (hours > 0) {
    return 'in ${hours}h';
  }
  if (minutes > 0) {
    return 'in ${minutes}m';
  }
  return 'now';
}

/// Human-readable time until an appointment, e.g. "2h 45m remaining".
String formatAppointmentTimeRemaining(int? milliseconds) {
  if (milliseconds == null || milliseconds <= 0) {
    return 'Starting now';
  }

  final totalMinutes = milliseconds ~/ (1000 * 60);
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;

  if (hours > 0 && minutes > 0) {
    return '${hours}h ${minutes}m remaining';
  }
  if (hours > 0) {
    return '${hours}h remaining';
  }
  if (minutes > 0) {
    return '${minutes}m remaining';
  }
  return 'Starting now';
}

/// Appointment day label: Today, Tomorrow, or full weekday date.
String formatAppointmentBookedDay(DateTime dateTime) {
  final local = dateTime.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(local.year, local.month, local.day);

  if (target == today) {
    return 'Today';
  }
  if (target == today.add(const Duration(days: 1))) {
    return 'Tomorrow';
  }
  return DateFormat('EEEE, MMM d').format(local);
}

/// Booked slot time, e.g. "2:30 PM".
String formatAppointmentBookedTime(DateTime dateTime) {
  return DateFormat('h:mm a').format(dateTime.toLocal());
}

/// Free messaging is always available — not gated on doctor approval.
bool canChatOnAppointment(AppointmentModel appointment) {
  return appointment.status != AppointmentStatus.declined &&
      appointment.status != AppointmentStatus.cancelled;
}

/// 24h follow-up A/V window after COMPLETED; APPROVED always allowed.
const Duration avCallFollowUpWindow = Duration(hours: 24);

const String avCallWindowEndedMessage =
    'Call window ended. Book a new appointment to call. Chat is still available.';

/// Whether audio/video may be started for this appointment (matches backend).
bool canPlaceAvCall(
  AppointmentModel appointment, {
  DateTime? now,
}) {
  if (appointment.canPlaceAvCall != null) {
    return appointment.canPlaceAvCall!;
  }

  final current = now ?? DateTime.now();
  if (appointment.status == AppointmentStatus.approved) {
    return true;
  }

  if (appointment.status == AppointmentStatus.completed) {
    final completedAt = appointment.completedAt;
    if (completedAt == null) {
      return false;
    }
    return current.difference(completedAt) <= avCallFollowUpWindow;
  }

  return false;
}

/// Merges API conversations with chat-eligible appointments from the local list.
/// Keeps one WhatsApp-style thread per patient (patient ↔ doctor).
List<ChatConversationModel> mergeChatConversations({
  required List<ChatConversationModel> fromApi,
  required List<AppointmentModel> appointments,
}) {
  final merged = <String, ChatConversationModel>{};

  void upsert(ChatConversationModel conversation) {
    final key = conversation.patientId;
    final existing = merged[key];
    if (existing == null) {
      merged[key] = conversation;
      return;
    }

    final existingTime = existing.lastMessageAt ?? existing.scheduledAt;
    final incomingTime = conversation.lastMessageAt ?? conversation.scheduledAt;

    if (incomingTime.isAfter(existingTime)) {
      merged[key] = ChatConversationModel(
        appointmentId: conversation.lastMessageAt != null
            ? conversation.appointmentId
            : existing.appointmentId,
        scheduledAt: conversation.scheduledAt.isAfter(existing.scheduledAt)
            ? conversation.scheduledAt
            : existing.scheduledAt,
        patientId: conversation.patientId,
        patientName: conversation.patientName.isNotEmpty
            ? conversation.patientName
            : existing.patientName,
        patientAvatarUrl:
            conversation.patientAvatarUrl ?? existing.patientAvatarUrl,
        lastMessage: conversation.lastMessage ?? existing.lastMessage,
        lastMessageAt: conversation.lastMessageAt ?? existing.lastMessageAt,
        unreadCount: conversation.unreadCount > existing.unreadCount
            ? conversation.unreadCount
            : existing.unreadCount,
        peerUserId: conversation.peerUserId ?? existing.peerUserId,
        peerOnline: conversation.peerOnline || existing.peerOnline,
        peerLastSeen: conversation.peerLastSeen ?? existing.peerLastSeen,
      );
      return;
    }

    if (existing.lastMessage == null && conversation.lastMessage != null) {
      merged[key] = ChatConversationModel(
        appointmentId: conversation.appointmentId,
        scheduledAt: existing.scheduledAt.isAfter(conversation.scheduledAt)
            ? existing.scheduledAt
            : conversation.scheduledAt,
        patientId: conversation.patientId,
        patientName: conversation.patientName.isNotEmpty
            ? conversation.patientName
            : existing.patientName,
        patientAvatarUrl:
            conversation.patientAvatarUrl ?? existing.patientAvatarUrl,
        lastMessage: conversation.lastMessage,
        lastMessageAt: conversation.lastMessageAt,
        unreadCount: conversation.unreadCount > existing.unreadCount
            ? conversation.unreadCount
            : existing.unreadCount,
        peerUserId: conversation.peerUserId ?? existing.peerUserId,
        peerOnline: conversation.peerOnline || existing.peerOnline,
        peerLastSeen: conversation.peerLastSeen ?? existing.peerLastSeen,
      );
      return;
    }

    if (existing.patientAvatarUrl == null &&
        conversation.patientAvatarUrl != null) {
      merged[key] = ChatConversationModel(
        appointmentId: existing.appointmentId,
        scheduledAt: existing.scheduledAt,
        patientId: existing.patientId,
        patientName: existing.patientName.isNotEmpty
            ? existing.patientName
            : conversation.patientName,
        patientAvatarUrl: conversation.patientAvatarUrl,
        lastMessage: existing.lastMessage,
        lastMessageAt: existing.lastMessageAt,
        unreadCount: existing.unreadCount,
        peerUserId: existing.peerUserId ?? conversation.peerUserId,
        peerOnline: existing.peerOnline || conversation.peerOnline,
        peerLastSeen: existing.peerLastSeen ?? conversation.peerLastSeen,
      );
    }
  }

  for (final conversation in fromApi) {
    upsert(conversation);
  }

  for (final appointment in appointments) {
    if (!canChatOnAppointment(appointment)) {
      continue;
    }
    upsert(
      ChatConversationModel(
        appointmentId: appointment.id,
        scheduledAt: appointment.scheduledAt,
        patientId: appointment.patientId,
        patientName: appointment.patient?.fullName ?? 'Patient',
        patientAvatarUrl: appointment.patient?.avatarUrl,
      ),
    );
  }

  final list = merged.values.toList();
  list.sort((a, b) {
    final aTime = a.lastMessageAt ?? a.scheduledAt;
    final bTime = b.lastMessageAt ?? b.scheduledAt;
    return bTime.compareTo(aTime);
  });
  return list;
}

/// Video calls require an approved appointment with successful payment.
bool canJoinVideoCall(AppointmentModel appointment) {
  if (appointment.status != AppointmentStatus.approved) {
    return false;
  }
  final payment = appointment.payment;
  return payment != null && payment.status == PaymentStatus.success;
}

/// Agora join: paid visit that is also inside the A/V call window.
bool canJoinAvCall(AppointmentModel appointment, {DateTime? now}) {
  final payment = appointment.payment;
  final paid = payment != null && payment.status == PaymentStatus.success;
  return paid && canPlaceAvCall(appointment, now: now);
}

/// Whether an appointment should appear as the patient's active home visit.
bool isActivePatientAppointment(AppointmentModel appointment) {
  if (appointment.status == AppointmentStatus.completed ||
      appointment.status == AppointmentStatus.cancelled ||
      appointment.status == AppointmentStatus.declined) {
    return false;
  }

  if (appointment.status == AppointmentStatus.pending) {
    // Pending bookings stay visible until the doctor acts, even after slot time.
    final daysSinceSlot = DateTime.now()
        .difference(appointment.scheduledAt)
        .inDays;
    return daysSinceSlot <= 30;
  }

  // Approved: show future slots and same-day / recent visits (24h grace).
  final diffMinutes = appointment.scheduledAt
      .difference(DateTime.now())
      .inMinutes;
  return diffMinutes >= -(24 * 60);
}

/// Banner eligibility: PENDING/APPROVED and strictly still in the future.
/// When [scheduledAt] <= now, the home banner must fall back to the default UI.
bool isUpcomingHomeHeroAppointment(AppointmentModel appointment) {
  if (appointment.status != AppointmentStatus.pending &&
      appointment.status != AppointmentStatus.approved) {
    return false;
  }

  return appointment.scheduledAt.toLocal().isAfter(DateTime.now());
}

/// Future PENDING/APPROVED appointments sorted soonest-first, deduped by id.
List<AppointmentModel> upcomingBannerAppointments(
  Iterable<AppointmentModel> appointments,
) {
  final filtered = appointments.where(isUpcomingHomeHeroAppointment).toList()
    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  final seen = <String>{};
  final unique = <AppointmentModel>[];
  for (final appointment in filtered) {
    if (seen.add(appointment.id)) {
      unique.add(appointment);
    }
  }
  return unique;
}

Map<String, AppointmentModel> _mergeAppointmentMaps({
  AppointmentModel? fromHome,
  List<AppointmentModel> fromHomeList = const [],
  List<AppointmentModel> fromProvider = const [],
}) {
  final byId = <String, AppointmentModel>{};
  if (fromHome != null) {
    byId[fromHome.id] = fromHome;
  }
  for (final appointment in fromHomeList) {
    byId[appointment.id] = appointment;
  }
  // Local mutations (book / cancel / approve / complete) overlay home cache.
  for (final appointment in fromProvider) {
    byId[appointment.id] = appointment;
  }
  return byId;
}

/// Merges home API + local provider lists; provider entries win (fresher status).
List<AppointmentModel> mergeAppointmentsForBanner({
  AppointmentModel? fromHome,
  List<AppointmentModel> fromHomeList = const [],
  List<AppointmentModel> fromProvider = const [],
}) {
  return upcomingBannerAppointments(
    _mergeAppointmentMaps(
      fromHome: fromHome,
      fromHomeList: fromHomeList,
      fromProvider: fromProvider,
    ).values,
  );
}

/// Doctor Today banner: keep pending + approved through today's visit window.
List<AppointmentModel> mergeAppointmentsForDoctorDashboard({
  List<AppointmentModel> fromHomeList = const [],
  List<AppointmentModel> fromProvider = const [],
}) {
  final filtered =
      _mergeAppointmentMaps(
          fromHomeList: fromHomeList,
          fromProvider: fromProvider,
        ).values.where(isActivePatientAppointment).toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  final seen = <String>{};
  final unique = <AppointmentModel>[];
  for (final appointment in filtered) {
    if (seen.add(appointment.id)) {
      unique.add(appointment);
    }
  }
  return unique;
}

AppointmentModel? resolveUpcomingPatientAppointment({
  AppointmentModel? fromHome,
  required List<AppointmentModel> fromAppointments,
}) {
  final upcoming = mergeAppointmentsForBanner(
    fromHome: fromHome,
    fromProvider: fromAppointments,
  );
  return upcoming.isEmpty ? null : upcoming.first;
}

int? countdownMsForAppointment(AppointmentModel appointment) {
  return appointment.scheduledAt
      .toLocal()
      .difference(DateTime.now())
      .inMilliseconds;
}

String initialsFromName(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) {
    return '?';
  }
  if (parts.length == 1) {
    final word = parts.first;
    return word.length >= 2
        ? word.substring(0, 2).toUpperCase()
        : word.toUpperCase();
  }
  return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
}

String formatVisitDate(DateTime dateTime) {
  return DateFormat('MMM d').format(dateTime);
}

String formatBookingBadgeMonth(DateTime dateTime) {
  return DateFormat('MMM').format(dateTime).toUpperCase();
}

String formatBookingBadgeDay(DateTime dateTime) {
  return DateFormat('d').format(dateTime);
}

String formatBookingTimeRow(DateTime dateTime) {
  return '${DateFormat('h:mm a').format(dateTime)} • ${DateFormat('EEE').format(dateTime)}';
}

String formatReviewDate(DateTime dateTime) {
  return DateFormat('EEEE, MMMM d').format(dateTime);
}

String formatMoney(double amount) {
  if (amount == amount.roundToDouble()) {
    return '\$${amount.toInt()}';
  }
  return '\$${amount.toStringAsFixed(2)}';
}

String formatMoneyFixed(double amount) {
  return '\$${amount.toStringAsFixed(2)}';
}

String formatScheduleDayLabel(DateTime dateTime) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(dateTime.year, dateTime.month, dateTime.day);

  if (target == today) {
    return 'Today';
  }
  if (target == today.add(const Duration(days: 1))) {
    return 'Tomorrow';
  }
  return DateFormat('MMM d').format(dateTime);
}

String formatStatusLabel(String status) {
  if (status == 'PENDING_PAYMENT') return 'Awaiting payment';
  if (status == 'APPROVED') return 'Approved';
  if (status == 'PENDING') return 'Pending approval';
  if (status == 'COMPLETED') return 'Completed';
  if (status == 'DECLINED') return 'Declined';
  if (status == 'CANCELLED') return 'Cancelled';
  if (status == 'EXPIRED') return 'Expired';
  return status;
}

String formatPatientDisplayId(String userId) {
  final suffix = userId.length > 5
      ? userId.substring(userId.length - 5).toUpperCase()
      : userId.toUpperCase();
  return 'PT-$suffix';
}

String formatPrescriptionDisplayId(String prescriptionId) {
  final suffix = prescriptionId.length > 4
      ? prescriptionId.substring(prescriptionId.length - 4).toUpperCase()
      : prescriptionId.toUpperCase();
  return 'RX-$suffix';
}

String formatProfileMetaLine({int? age, required String phone}) {
  final parts = <String>[];
  if (age != null) {
    parts.add('$age');
  }
  if (phone.isNotEmpty) {
    parts.add(phone);
  }
  if (parts.isEmpty) {
    return 'Patient account';
  }
  return parts.join(' • ');
}

String formatNotificationRelativeTime(DateTime dateTime) {
  final diff = DateTime.now().difference(dateTime);
  if (diff.inMinutes < 1) {
    return 'Now';
  }
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes}m';
  }
  if (diff.inHours < 24) {
    return '${diff.inHours}h';
  }
  if (diff.inDays < 7) {
    return '${diff.inDays}d';
  }
  if (diff.inDays < 30) {
    return '${diff.inDays ~/ 7}w';
  }
  if (diff.inDays < 365) {
    return '${diff.inDays ~/ 30}mo';
  }
  return '${diff.inDays ~/ 365}y';
}

String phoneLocalPart(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('252') && digits.length > 3) {
    return digits.substring(3);
  }
  if (digits.startsWith('0') && digits.length > 1) {
    return digits.substring(1);
  }
  return digits;
}

String normalizePhoneNumber(String input) {
  final digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('252')) {
    return digits;
  }
  if (digits.startsWith('0')) {
    return '252${digits.substring(1)}';
  }
  return '252$digits';
}

String formatDisplayPhone(String phone) {
  final local = phoneLocalPart(phone);
  if (local.length >= 9) {
    return '+252 ${local.substring(0, 3)} ${local.substring(3, 6)} ${local.substring(6)}';
  }
  if (local.isEmpty) {
    return '+252';
  }
  return '+252 $local';
}

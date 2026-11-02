DateTime parseDateTime(dynamic value) {
  if (value is DateTime) {
    // Normalize to local so day/time labels and "is upcoming" checks agree.
    return value.isUtc ? value.toLocal() : value;
  }
  return DateTime.parse(value as String).toLocal();
}

DateTime? parseDateTimeOrNull(dynamic value) {
  if (value == null) {
    return null;
  }
  return parseDateTime(value);
}

double parseDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

int parseInt(dynamic value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

String? parseStringOrNull(dynamic value) {
  if (value == null) {
    return null;
  }
  return value as String;
}

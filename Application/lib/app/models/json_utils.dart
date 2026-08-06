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
  return (value as num).toDouble();
}

int parseInt(dynamic value) {
  return (value as num).toInt();
}

String? parseStringOrNull(dynamic value) {
  if (value == null) {
    return null;
  }
  return value as String;
}

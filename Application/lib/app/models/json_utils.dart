DateTime parseDateTime(dynamic value) {
  if (value is DateTime) {
    return value;
  }
  return DateTime.parse(value as String);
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

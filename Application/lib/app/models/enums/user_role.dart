enum UserRole {
  patient,
  doctor;

  String get value {
    if (this == UserRole.patient) return 'PATIENT';
    return 'DOCTOR';
  }

  static UserRole fromString(String value) {
    if (value == 'DOCTOR') return UserRole.doctor;
    return UserRole.patient;
  }
}

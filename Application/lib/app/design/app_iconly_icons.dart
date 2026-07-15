import 'package:flutter/material.dart';

/// Semantic Iconly icons using flutter_iconly fonts without extending [IconData].
abstract final class AppIconly {
  static const String _light = 'IconlyLight';
  static const String _bold = 'IconlyBold';
  static const String _package = 'flutter_iconly';

  // Navigation
  static const IconData home = IconData(
    0xe036,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData homeBold = IconData(
    0xe035,
    fontFamily: _bold,
    fontPackage: _package,
  );
  static const IconData visits = IconData(
    0xe01c,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData visitsBold = IconData(
    0xe01c,
    fontFamily: _bold,
    fontPackage: _package,
  );
  static const IconData chat = IconData(
    0xe024,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData chatBold = IconData(
    0xe024,
    fontFamily: _bold,
    fontPackage: _package,
  );
  static const IconData records = IconData(
    0xe02b,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData profile = IconData(
    0xe04b,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData recordsBold = IconData(
    0xe02a,
    fontFamily: _bold,
    fontPackage: _package,
  );
  static const IconData add = IconData(
    0xe04a,
    fontFamily: _bold,
    fontPackage: _package,
  );

  // Header & alerts
  static const IconData notification = IconData(
    0xe041,
    fontFamily: _light,
    fontPackage: _package,
  );

  // Consultation & scheduling
  static const IconData video = IconData(
    0xe05c,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData videoBold = IconData(
    0xe05c,
    fontFamily: _bold,
    fontPackage: _package,
  );
  static const IconData calendar = IconData(
    0xe01c,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData time = IconData(
    0xe058,
    fontFamily: _light,
    fontPackage: _package,
  );

  // Quick actions
  static const IconData message = IconData(
    0xe03e,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData medicines = IconData(
    0xe057,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData labResults = IconData(
    0xe02a,
    fontFamily: _light,
    fontPackage: _package,
  );

  // Prescriptions & documents
  static const IconData prescription = IconData(
    0xe057,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData download = IconData(
    0xe02c,
    fontFamily: _light,
    fontPackage: _package,
  );

  // People & reviews
  static const IconData person = IconData(
    0xe04b,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData star = IconData(
    0xe053,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData starBold = IconData(
    0xe053,
    fontFamily: _bold,
    fontPackage: _package,
  );
  static const IconData category = IconData(
    0xe022,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData danger = IconData(
    0xe026,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData work = IconData(
    0xe063,
    fontFamily: _light,
    fontPackage: _package,
  );

  // Arrows & misc
  static const IconData chevronRight = IconData(
    0xe00e,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData arrowBack = IconData(
    0xe009,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData phone = IconData(
    0xe01f,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData info = IconData(
    0xe039,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData emptyCalendar = IconData(
    0xe01c,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData radioOn = IconData(
    0xe055,
    fontFamily: _bold,
    fontPackage: _package,
  );
  static const IconData radioOff = IconData(
    0xe055,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData wallet = IconData(
    0xe062,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData close = IconData(
    0xe025,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData heart = IconData(
    0xe034,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData edit = IconData(
    0xe02e,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData shield = IconData(
    0xe050,
    fontFamily: _light,
    fontPackage: _package,
  );
  static const IconData logout = IconData(
    0xe03d,
    fontFamily: _light,
    fontPackage: _package,
  );
}

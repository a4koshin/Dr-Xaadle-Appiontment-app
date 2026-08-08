import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Reusable ScreenUtil helpers for consistent responsive sizing.
///
/// Initialize once via [AppResponsive.wrap] around [MaterialApp].
/// Then use on any screen:
///
/// ```dart
/// AppResponsive.w(20)
/// AppResponsive.h(16)
/// AppResponsive.sp(14)
/// AppResponsive.r(12)
/// ```
///
/// Or the short extensions after importing this file:
/// `20.rw`, `16.rh`, `14.rsp`, `12.rr`
abstract final class AppResponsive {
  /// Reference phone size used for design.
  ///
  /// Slightly larger than iPhone X (375×812) so `.w` / `.h` / `.sp` / `.r`
  /// render a bit smaller on modern phones without changing every screen.
  static const Size designSize = Size(414, 896);

  /// Min text scale so small phones stay readable.
  static const double minTextAdapt = 1;

  /// Wrap your [MaterialApp] so `.w` / `.h` / `.sp` / `.r` work app-wide.
  static Widget wrap({required Widget Function(BuildContext, Widget?) builder}) {
    return ScreenUtilInit(
      designSize: designSize,
      minTextAdapt: true,
      splitScreenMode: true,
      builder: builder,
    );
  }

  /// Scale width from design px.
  static double w(num width) => width.w;

  /// Scale height from design px.
  static double h(num height) => height.h;

  /// Scale radius / general length from design px.
  static double r(num value) => value.r;

  /// Scale font size from design px.
  static double sp(num fontSize) => fontSize.sp;

  /// Uniform scale (min of width/height scale).
  static double sm(num value) => ScreenUtil().radius(value.toDouble());

  /// Screen width.
  static double get screenWidth => 1.sw;

  /// Screen height.
  static double get screenHeight => 1.sh;

  /// Status bar height.
  static double get statusBarHeight => ScreenUtil().statusBarHeight;

  /// Bottom safe area (home indicator).
  static double get bottomBarHeight => ScreenUtil().bottomBarHeight;

  /// Horizontal padding used across screens.
  static EdgeInsets get pagePadding => EdgeInsets.symmetric(horizontal: 20.w);

  /// Page padding with custom vertical insets.
  static EdgeInsets pageInsets({
    double top = 0,
    double bottom = 0,
  }) {
    return EdgeInsets.fromLTRB(20.w, top.h, 20.w, bottom.h);
  }

  /// Sized box helpers.
  static SizedBox gapW(num width) => SizedBox(width: width.w);

  static SizedBox gapH(num height) => SizedBox(height: height.h);

  /// Whether the device is considered a tablet/wide layout.
  static bool get isTablet => screenWidth >= 600;

  /// Whether the device is a compact phone width.
  static bool get isCompact => screenWidth < 360;
}

/// Short responsive extensions for design numbers.
extension AppResponsiveNum on num {
  double get rw => toDouble().w;
  double get rh => toDouble().h;
  double get rr => toDouble().r;
  double get rsp => toDouble().sp;
}

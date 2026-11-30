import 'dart:math' as math;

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

  /// Caps ScreenUtil text growth on large tablets (no maxTextAdapt in 5.9.x).
  static const double maxTextScale = 1.2;

  /// Auth forms (login, register, OTP, etc.).
  static const double authContentMaxWidth = 500;

  /// Homes, lists, booking/payment forms on tablet.
  static const double pageContentMaxWidth = 720;

  /// Chat bubble width cap on wide screens.
  static const double chatBubbleMaxWidth = 420;

  /// Availability slot chip width cap.
  static const double slotChipMaxWidth = 140;

  /// Bottom nav content width on tablet (keeps icons from edge extremes).
  static const double navContentMaxWidth = 560;

  /// Logical tap-target height (avoids `48.h` clipping/oversize on iPad).
  static const double tapTargetHeight = 48;

  /// Wrap your [MaterialApp] so `.w` / `.h` / `.sp` / `.r` work app-wide.
  static Widget wrap({required Widget Function(BuildContext, Widget?) builder}) {
    return ScreenUtilInit(
      designSize: designSize,
      minTextAdapt: true,
      splitScreenMode: true,
      fontSizeResolver: _cappedFontSize,
      builder: builder,
    );
  }

  static double _cappedFontSize(num fontSize, ScreenUtil instance) {
    final scale = math.min(instance.scaleText, maxTextScale);
    return fontSize * scale;
  }

  /// Scale width from design px.
  static double w(num width) => width.w;

  /// Scale height from design px.
  static double h(num height) => height.h;

  /// Scale radius / general length from design px.
  static double r(num value) => value.r;

  /// Scale font size from design px (already capped via [wrap]).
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

  /// Stable control height: ScreenUtil on phones, logical 48 on tablets.
  static double get controlHeight => isTablet ? tapTargetHeight : 48.h;

  /// Centers [child] with a max width. Safe on phones (parent already narrower).
  ///
  /// Forces [child] to the capped width so rows/`Expanded` still lay out.
  /// Does not expand vertically beyond [child] when the parent is a short
  /// slot (e.g. bottom nav) — prefer not wrapping those with this helper.
  static Widget constrainContent({
    required Widget child,
    double maxWidth = pageContentMaxWidth,
    Alignment alignment = Alignment.topCenter,
  }) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }

  /// Slot chip width: 3-up on phone, capped on tablet.
  static double slotChipWidth(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).width;
    final usable = math.min(screen, pageContentMaxWidth) - 60;
    return math.min(usable / 3, slotChipMaxWidth);
  }

  /// Chat bubble max width for the current screen.
  static double bubbleMaxWidth(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).width;
    return math.min(screen * 0.78, chatBubbleMaxWidth);
  }
}

/// Short responsive extensions for design numbers.
extension AppResponsiveNum on num {
  double get rw => toDouble().w;
  double get rh => toDouble().h;
  double get rr => toDouble().r;
  double get rsp => toDouble().sp;
}

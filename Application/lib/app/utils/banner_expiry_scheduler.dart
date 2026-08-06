import 'dart:async';

/// One-shot timer that fires when a banner appointment expires.
///
/// Cancels any previous timer before arming a new one so navigation /
/// rebuilds / hot reload cannot stack duplicate timers.
class BannerExpiryScheduler {
  Timer? _timer;
  DateTime? _armedFor;

  /// Whether a timer is currently armed for a future expiry.
  bool get isArmed => _timer != null && _armedFor != null;

  /// Arm a timer for [expiry].
  ///
  /// By default no-ops if already armed for the same instant (avoids churn
  /// from rebuilds). Pass [force] after app resume / clock changes so the
  /// delay is recomputed from the latest [DateTime.now] even if expiry is
  /// unchanged.
  ///
  /// Calls [onExpired] once when that time is reached (or immediately if past).
  void ensure({
    required DateTime? expiry,
    required void Function() onExpired,
    required bool Function() isMounted,
    bool force = false,
  }) {
    if (expiry == null) {
      cancel();
      return;
    }

    final localExpiry = expiry.toLocal();
    if (!force &&
        _timer != null &&
        _armedFor != null &&
        _armedFor!.isAtSameMomentAs(localExpiry)) {
      return;
    }

    // Always clear the previous timer first — never stack duplicates.
    cancel();
    _armedFor = localExpiry;

    final delay = localExpiry.difference(DateTime.now());
    if (delay <= Duration.zero) {
      _armedFor = null;
      // Avoid setState during build.
      scheduleMicrotask(() {
        if (isMounted()) {
          onExpired();
        }
      });
      return;
    }

    _timer = Timer(delay, () {
      _timer = null;
      _armedFor = null;
      if (isMounted()) {
        onExpired();
      }
    });
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    _armedFor = null;
  }
}

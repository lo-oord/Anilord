import 'package:anilord/features/auth/presentation/username_rules.dart';

/// A small client-side throttle for live handle checks: at most
/// [maxChecks] checks per [window], so the free quota is protected. The
/// clock can be replaced in tests.
class UsernameCheckThrottle {
  UsernameCheckThrottle({
    this.maxChecks = 10,
    this.window = const Duration(seconds: 10),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final int maxChecks;
  final Duration window;
  final DateTime Function() _clock;
  final List<DateTime> _recent = <DateTime>[];

  /// Whether a check may start now.
  bool get canCheck {
    final DateTime now = _clock();
    _recent.removeWhere((DateTime time) => now.difference(time) >= window);
    return _recent.length < maxChecks;
  }

  /// How long to wait before the next check is allowed.
  Duration get wait {
    if (canCheck) return Duration.zero;
    final DateTime now = _clock();
    return window - now.difference(_recent.first);
  }

  /// Records a check that is starting now.
  void record() {
    final DateTime now = _clock();
    _recent.removeWhere((DateTime time) => now.difference(time) >= window);
    _recent.add(now);
  }

  void reset() => _recent.clear();
}

/// The handle lookups of one session: a name that was checked once is not
/// checked again.
class UsernameCheckCache {
  final Map<String, bool> _results = <String, bool>{};

  bool? result(String username) => _results[normalizeUsername(username)];

  void put(String username, bool available) =>
      _results[normalizeUsername(username)] = available;

  void clear() => _results.clear();
}

/// The status line under the handle field.
enum UsernameStatus {
  /// Nothing typed yet.
  empty,

  /// The handle is structurally invalid.
  invalid,

  /// A lookup is running.
  checking,

  /// The handle is free (confirmed by the server).
  available,

  /// The handle is taken.
  taken,

  /// The lookup could not run (network): never shown as available.
  unknown,
}

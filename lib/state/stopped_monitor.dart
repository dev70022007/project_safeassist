import 'dart:async';

import '../core/constants.dart';

/// Monitors each chair for staying in `STOPPED_STATIC` or `SLOWING`
/// continuously for [threshold] (30 s) without a drive command (Section 4 FR8).
class StoppedMonitor {
  StoppedMonitor({
    required this.onStoppedTooLong,
    this.threshold = AppConstants.stoppedTooLongNotification,
  });

  final void Function(String chairId) onStoppedTooLong;
  final Duration threshold;

  final Map<String, Timer> _timers = {};
  final Set<String> _notified = {};
  bool _disposed = false;

  static bool isStoppedState(ChairState state) {
    return state == ChairState.stoppedStatic || state == ChairState.slowing;
  }

  /// Updates monitoring for [chairId] based on its latest [state].
  void onStatus(String chairId, ChairState state) {
    if (_disposed) return;

    if (isStoppedState(state)) {
      if (_notified.contains(chairId) || _timers.containsKey(chairId)) {
        return;
      }
      _startTimer(chairId);
    } else {
      _cancelChair(chairId);
    }
  }

  /// Resets the stopped timer when the user sends a drive command.
  void onDriveCommand(String chairId) {
    if (_disposed) return;
    if (_timers.containsKey(chairId)) {
      _timers.remove(chairId)?.cancel();
      _startTimer(chairId);
    }
  }

  void _startTimer(String chairId) {
    _timers[chairId] = Timer(threshold, () {
      _timers.remove(chairId);
      if (_disposed) return;
      _notified.add(chairId);
      onStoppedTooLong(chairId);
    });
  }

  /// Cancels monitoring for [chairId] on disconnect or communication fault.
  void onDisconnect(String chairId) => _cancelChair(chairId);

  /// Cancels monitoring when [chairId] is removed.
  void removeChair(String chairId) => _cancelChair(chairId);

  void _cancelChair(String chairId) {
    _timers.remove(chairId)?.cancel();
    _notified.remove(chairId);
  }

  /// Cancels all active timers.
  void dispose() {
    _disposed = true;
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    _notified.clear();
  }
}

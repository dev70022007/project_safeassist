/// Configuration constants, protocol bounds, and marker coordinates for SafeAssist.
///
/// All defaults from Section 5.2, Section 5.3, and Version 1.1 decisions (D1–D7)
/// live here so they can be adjusted without modifying application logic.
library;

/// 2D coordinates in centimetres relative to the chair's reference point.
class MarkerCoordinates {
  const MarkerCoordinates(this.x, this.y);

  /// X coordinate in centimetres.
  final int x;

  /// Y coordinate in centimetres.
  final int y;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MarkerCoordinates && x == other.x && y == other.y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => '($x, $y)';
}

/// All supported chair states from Section 4.2 (Table 2).
///
/// Note: Per Version 1.1 (D1), there is no FREE state; IDLE is the
/// dispatch-eligible state.
enum ChairState {
  idle('IDLE'),
  moving('MOVING'),
  slowing('SLOWING'),
  stoppedStatic('STOPPED_STATIC'),
  estop('ESTOP'),
  dispatch('DISPATCH'),
  fault('FAULT'),
  unknown('UNKNOWN');

  const ChairState(this.wireValue);

  /// Exact string transmitted in `ST:...,S=<value>,...`.
  final String wireValue;

  /// Parses a wire string into a [ChairState], returning [ChairState.unknown]
  /// for unrecognised values (Section 4.2, D6).
  static ChairState fromWire(String value) {
    for (final state in ChairState.values) {
      if (state.wireValue == value) {
        return state;
      }
    }
    return ChairState.unknown;
  }
}

/// WebSocket link states shown in the persistent banner (Section 3.1).
enum LinkState {
  connected('Connected'),
  reconnecting('Reconnecting'),
  disconnected('Disconnected');

  const LinkState(this.label);

  final String label;
}

/// Application-wide constants and defaults.
abstract final class AppConstants {
  // Network defaults (Section 5.3)
  static const int defaultChairPort = 81;

  // Dispatch & marker defaults (Section 5.3, D3)
  static const int defaultMarkerCount = 9;
  static const int minMarkerId = 1;
  static const int maxMarkerId = 9;
  static const int minBatteryForAutoDispatch = 20;

  /// Marker coordinates in centimetres:
  /// Marker `n` (1..9) has `x = ((n - 1) % 3) * 100`, `y = ((n - 1) ~/ 3) * 100`.
  static final Map<int, MarkerCoordinates> markerCoordinates =
      Map.unmodifiable({
    for (int n = minMarkerId; n <= maxMarkerId; n++)
      n: MarkerCoordinates(((n - 1) % 3) * 100, ((n - 1) ~/ 3) * 100),
  });

  // Alert history (Section 5.3)
  static const int alertHistorySizePerChair = 100;

  // Timing values (Section 5.2, Table 4)
  static const Duration heartbeatInterval = Duration(milliseconds: 300);
  static const Duration statusInterval = Duration(milliseconds: 500);
  static const Duration chairWatchdogTimeout = Duration(seconds: 1);
  static const Duration applicationFaultTimeout = Duration(seconds: 3);
  static const List<Duration> reconnectBackoff = [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 4),
    Duration(seconds: 5),
  ];
  static const Duration stoppedTooLongNotification = Duration(seconds: 30);

  // Protocol validation ranges (D4, D7)
  static const int minDistanceCm = 0;
  static const int maxDistanceCm = 400;
  static const int noValidDistanceReading = -1;
  static const double minSpeedMps = 0.0;
  static const double maxSpeedMps = 2.0;
  static const int minBatteryPercent = 0;
  static const int maxBatteryPercent = 100;

  // Display placeholder for unreceived or invalid values (D4)
  static const String missingValueDisplay = '--';

  // Chair state wire list (Section 5.3)
  static const List<ChairState> chairStates = ChairState.values;
}

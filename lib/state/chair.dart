import '../core/constants.dart';

/// Represents a known smart wheelchair and its latest telemetry/position state.
class Chair {
  Chair({
    required this.id,
    required this.name,
    required this.host,
    this.port = AppConstants.defaultChairPort,
    this.x = 0,
    this.y = 0,
    this.isSimulated = false,
    this.linkState = LinkState.disconnected,
    this.state = ChairState.unknown,
    this.distanceCm,
    this.speedMps,
    this.batteryPercent,
    this.lastWarning,
  });

  final String id;
  String name;
  String host;
  int port;
  final bool isSimulated;

  /// Chair X position in centimetres (starts at 0, updated on ARRIVED or edit).
  int x;

  /// Chair Y position in centimetres (starts at 0, updated on ARRIVED or edit).
  int y;

  LinkState linkState;
  ChairState state;
  bool communicationFault = false;
  int? distanceCm;
  double? speedMps;
  int? batteryPercent;
  String? lastWarning;

  /// Display string for distance (`--` when unreceived or invalid).
  String get distanceDisplay =>
      distanceCm?.toString() ?? AppConstants.missingValueDisplay;

  /// Display string for speed (`--` when unreceived or invalid).
  String get speedDisplay =>
      speedMps?.toStringAsFixed(2) ?? AppConstants.missingValueDisplay;

  /// Display string for battery (`--` when unreceived or invalid).
  String get batteryDisplay =>
      batteryPercent != null
          ? '$batteryPercent%'
          : AppConstants.missingValueDisplay;

  /// Squared straight-line distance in cm^2 to [target].
  int squaredDistanceTo(MarkerCoordinates target) {
    final dx = x - target.x;
    final dy = y - target.y;
    return (dx * dx) + (dy * dy);
  }
}

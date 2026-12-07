import '../core/constants.dart';

/// Manual drive directions from Section 5 (Table 3).
enum DriveDirection {
  forward('F'),
  backward('B'),
  left('L'),
  right('R'),
  stop('S');

  const DriveDirection(this.code);

  final String code;

  String toWire() => 'CMD:$code';
}

/// Outgoing messages sent from the application to a chair (Section 5, Table 3).
sealed class OutgoingMessage {
  const OutgoingMessage();

  String toWire();
}

/// Drive command: `CMD:F`, `CMD:B`, `CMD:L`, `CMD:R`, or `CMD:S`.
class DriveCommandMessage extends OutgoingMessage {
  const DriveCommandMessage(this.direction);

  final DriveDirection direction;

  @override
  String toWire() => direction.toWire();
}

/// Dispatch command: `DISPATCH:x,y` in centimetres from the chair's reference point.
class DispatchCommandMessage extends OutgoingMessage {
  const DispatchCommandMessage(this.x, this.y);

  final int x;
  final int y;

  @override
  String toWire() => 'DISPATCH:$x,$y';
}

/// Heartbeat message: `HEARTBEAT`, sent every 300 ms while connected.
class HeartbeatMessage extends OutgoingMessage {
  const HeartbeatMessage();

  @override
  String toWire() => 'HEARTBEAT';
}

/// Alert types sent from a chair (Section 5, Table 3).
enum AlertType {
  movingObj('MOVING_OBJ', 'Moving obstacle detected'),
  estop('ESTOP', 'Emergency stop pressed'),
  fault('FAULT', 'Chair fault detected');

  const AlertType(this.wireValue, this.description);

  final String wireValue;
  final String description;

  static AlertType? fromWire(String value) {
    for (final type in AlertType.values) {
      if (type.wireValue == value) {
        return type;
      }
    }
    return null;
  }
}

/// Incoming messages received from a chair (Section 5, Table 3).
sealed class IncomingMessage {
  const IncomingMessage();
}

/// Parsed `ST:D=...,V=...,S=...,B=...` status message.
///
/// Null numeric fields represent invalid, out-of-range, or `-1` ("no valid
/// reading") values, which are displayed as `--` (D4, D5).
class StatusMessage extends IncomingMessage {
  const StatusMessage({
    required this.distanceCm,
    required this.speedMps,
    required this.state,
    required this.batteryPercent,
    this.warnings = const [],
  });

  final int? distanceCm;
  final double? speedMps;
  final ChairState state;
  final int? batteryPercent;

  /// Non-fatal warnings generated while validating fields (D5, D6).
  final List<String> warnings;
}

/// Parsed `ALERT:<type>` message.
class AlertMessage extends IncomingMessage {
  const AlertMessage(this.type);

  final AlertType type;
}

/// Parsed `ARRIVED:<id>` message where `id` is an integer 1..9 (D7).
class ArrivedMessage extends IncomingMessage {
  const ArrivedMessage(this.markerId);

  final int markerId;
}

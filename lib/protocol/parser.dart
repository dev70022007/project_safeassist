import '../core/constants.dart';
import 'messages.dart';

/// Callback for logging parser warnings and ignored malformed messages.
typedef ProtocolLogCallback = void Function(String message);

/// Parses incoming plain-text WebSocket frames from a chair controller.
///
/// Implements Section 5, Section 5.1, and Version 1.1 decisions D4–D7:
/// - Never throws on malformed or out-of-range input.
/// - `ST:` must have exactly 4 fields in order `D, V, S, B`.
/// - Out-of-range `D`, `V`, `B` values become `null` (display `--`) with a log.
/// - Unrecognised `S` values map to [ChairState.unknown] with a warning.
/// - `ARRIVED:id` accepts integers `1..9`; other values are ignored and logged.
class ProtocolParser {
  ProtocolParser({ProtocolLogCallback? onLog}) : _onLog = onLog;

  final ProtocolLogCallback? _onLog;

  void _log(String message) {
    _onLog?.call(message);
  }

  /// Parses a single WebSocket frame [raw].
  ///
  /// Returns `null` if the message is empty, has an unrecognised prefix, or
  /// violates the required structure.
  IncomingMessage? parse(String raw) {
    if (raw.isEmpty || raw.contains('\n') || raw.contains('\r')) {
      _log('Ignored empty or multiline frame');
      return null;
    }

    if (raw.startsWith('ST:')) {
      return _parseStatus(raw.substring(3));
    }
    if (raw.startsWith('ALERT:')) {
      return _parseAlert(raw.substring(6));
    }
    if (raw.startsWith('ARRIVED:')) {
      return _parseArrived(raw.substring(8));
    }

    _log('Ignored unrecognised message: $raw');
    return null;
  }

  StatusMessage? _parseStatus(String payload) {
    final parts = payload.split(',');
    if (parts.length != 4) {
      _log('Ignored ST message with wrong field count: ST:$payload');
      return null;
    }

    if (!parts[0].startsWith('D=') ||
        !parts[1].startsWith('V=') ||
        !parts[2].startsWith('S=') ||
        !parts[3].startsWith('B=')) {
      _log('Ignored ST message with wrong field order or keys: ST:$payload');
      return null;
    }

    final warnings = <String>[];

    final rawD = parts[0].substring(2);
    final int? distanceCm = _parseDistance(rawD, warnings);

    final rawV = parts[1].substring(2);
    final double? speedMps = _parseSpeed(rawV, warnings);

    final rawS = parts[2].substring(2);
    final ChairState state = _parseState(rawS, warnings);

    final rawB = parts[3].substring(2);
    final int? batteryPercent = _parseBattery(rawB, warnings);

    return StatusMessage(
      distanceCm: distanceCm,
      speedMps: speedMps,
      state: state,
      batteryPercent: batteryPercent,
      warnings: List.unmodifiable(warnings),
    );
  }

  int? _parseDistance(String raw, List<String> warnings) {
    final parsed = int.tryParse(raw);
    if (parsed == null) {
      final msg = 'Invalid D value "$raw" in ST message';
      _log(msg);
      warnings.add(msg);
      return null;
    }
    if (parsed == AppConstants.noValidDistanceReading) {
      // D4: -1 means no valid reading, shown as "--".
      return null;
    }
    if (parsed < AppConstants.minDistanceCm ||
        parsed > AppConstants.maxDistanceCm) {
      final msg = 'Out-of-range D value "$raw" in ST message';
      _log(msg);
      warnings.add(msg);
      return null;
    }
    return parsed;
  }

  double? _parseSpeed(String raw, List<String> warnings) {
    final parsed = double.tryParse(raw);
    if (parsed == null || !parsed.isFinite) {
      final msg = 'Invalid V value "$raw" in ST message';
      _log(msg);
      warnings.add(msg);
      return null;
    }
    if (parsed < AppConstants.minSpeedMps ||
        parsed > AppConstants.maxSpeedMps) {
      final msg = 'Out-of-range V value "$raw" in ST message';
      _log(msg);
      warnings.add(msg);
      return null;
    }
    return parsed;
  }

  ChairState _parseState(String raw, List<String> warnings) {
    final state = ChairState.fromWire(raw);
    // Section 4.2: UNKNOWN is used by the application only, for unrecognised values.
    if (state == ChairState.unknown) {
      final msg = 'Unrecognised S value "$raw" in ST message';
      _log(msg);
      warnings.add(msg);
    }
    return state;
  }

  int? _parseBattery(String raw, List<String> warnings) {
    final parsed = int.tryParse(raw);
    if (parsed == null) {
      final msg = 'Invalid B value "$raw" in ST message';
      _log(msg);
      warnings.add(msg);
      return null;
    }
    if (parsed < AppConstants.minBatteryPercent ||
        parsed > AppConstants.maxBatteryPercent) {
      final msg = 'Out-of-range B value "$raw" in ST message';
      _log(msg);
      warnings.add(msg);
      return null;
    }
    return parsed;
  }

  AlertMessage? _parseAlert(String payload) {
    final type = AlertType.fromWire(payload);
    if (type == null) {
      _log('Ignored unrecognised ALERT message: ALERT:$payload');
      return null;
    }
    return AlertMessage(type);
  }

  ArrivedMessage? _parseArrived(String payload) {
    final markerId = int.tryParse(payload);
    if (markerId == null ||
        markerId < AppConstants.minMarkerId ||
        markerId > AppConstants.maxMarkerId) {
      _log('Ignored invalid ARRIVED marker id: ARRIVED:$payload');
      return null;
    }
    return ArrivedMessage(markerId);
  }
}

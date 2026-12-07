import 'dart:async';

import '../core/constants.dart';
import 'chair_socket.dart';
import 'messages.dart';
import 'parser.dart';

/// In-memory simulated wheelchair socket for phone-only Demo Mode.
///
/// Runs entirely inside the Flutter app with no network or WebSocket server,
/// emitting Version 1.1 `ST:`, `ALERT:`, and `ARRIVED:` messages through
/// [ProtocolParser].
class SimulatedChairSocket extends ChairSocket {
  SimulatedChairSocket({
    required super.onMessage,
    required super.onLinkStateChanged,
    this.initialBattery = 87,
    this.initialDistanceCm = 120,
    this.dispatchTravelDuration = const Duration(milliseconds: 1500),
    ProtocolParser? parser,
  })  : _parser = parser ?? ProtocolParser(),
        _batteryPercent = initialBattery,
        _distanceCm = initialDistanceCm,
        super(host: 'demo.local', port: 0);

  final ProtocolParser _parser;
  final int initialBattery;
  final int initialDistanceCm;
  final Duration dispatchTravelDuration;

  Timer? _statusTimer;
  Timer? _dispatchTimer;
  LinkState _simLinkState = LinkState.disconnected;
  bool _disposed = false;

  int _distanceCm;
  double _speedMps = 0.0;
  ChairState _state = ChairState.idle;
  int _batteryPercent;

  @override
  LinkState get linkState => _simLinkState;

  @override
  bool get hasConnection => _simLinkState == LinkState.connected;

  @override
  Future<void> connect() async {
    if (_disposed) return;
    _setSimLinkState(LinkState.connected);
    _emitStatus();
    _statusTimer?.cancel();
    _statusTimer = Timer.periodic(
      AppConstants.statusInterval,
      (_) => _tickStatus(),
    );
  }

  void _tickStatus() {
    if (_simLinkState != LinkState.connected || _disposed) return;
    if (_state == ChairState.moving || _state == ChairState.dispatch) {
      _distanceCm = (_distanceCm - 2).clamp(20, 400);
    }
    _emitStatus();
  }

  void _emitStatus() {
    final frame =
        'ST:D=$_distanceCm,V=${_speedMps.toStringAsFixed(2)},S=${_state.wireValue},B=$_batteryPercent';
    final parsed = _parser.parse(frame);
    if (parsed != null) {
      onMessage(parsed);
    }
  }

  @override
  bool sendDrive(DriveDirection direction) {
    if (direction == DriveDirection.stop) {
      return sendStop();
    }
    if (_simLinkState != LinkState.connected) return false;
    _dispatchTimer?.cancel();
    _state = ChairState.moving;
    _speedMps =
        (direction == DriveDirection.forward ||
                direction == DriveDirection.backward)
            ? 0.40
            : 0.20;
    if (direction == DriveDirection.forward) {
      _distanceCm = (_distanceCm - 5).clamp(0, 400);
    }
    _emitStatus();
    return true;
  }

  @override
  bool sendStop() {
    if (_simLinkState != LinkState.connected) return false;
    _dispatchTimer?.cancel();
    _state = ChairState.idle;
    _speedMps = 0.0;
    _emitStatus();
    return true;
  }

  @override
  bool sendDispatch(int x, int y) {
    if (_simLinkState != LinkState.connected) return false;
    _dispatchTimer?.cancel();
    _state = ChairState.dispatch;
    _speedMps = 0.50;
    _emitStatus();

    final markerId = _findMarkerId(x, y);
    if (markerId != null) {
      _dispatchTimer = Timer(dispatchTravelDuration, () {
        if (_disposed || _simLinkState != LinkState.connected) return;
        _state = ChairState.idle;
        _speedMps = 0.0;
        if (_batteryPercent > 0) {
          _batteryPercent = (_batteryPercent - 1).clamp(0, 100);
        }
        _emitStatus();
        final arrived = _parser.parse('ARRIVED:$markerId');
        if (arrived != null) {
          onMessage(arrived);
        }
      });
    }
    return true;
  }

  /// Triggers a simulated `ALERT:<type>` message on this chair.
  void triggerAlert(AlertType type) {
    if (_simLinkState != LinkState.connected || _disposed) return;
    if (type == AlertType.estop) {
      _state = ChairState.estop;
      _speedMps = 0.0;
    } else if (type == AlertType.fault) {
      _state = ChairState.fault;
      _speedMps = 0.0;
    }
    final parsed = _parser.parse('ALERT:${type.wireValue}');
    if (parsed != null) {
      onMessage(parsed);
    }
    _emitStatus();
  }

  int? _findMarkerId(int x, int y) {
    for (final entry in AppConstants.markerCoordinates.entries) {
      if (entry.value.x == x && entry.value.y == y) {
        return entry.key;
      }
    }
    return null;
  }

  void _setSimLinkState(LinkState next) {
    if (_simLinkState == next) return;
    _simLinkState = next;
    onLinkStateChanged(next);
  }

  @override
  Future<void> disconnect() async {
    _statusTimer?.cancel();
    _statusTimer = null;
    _dispatchTimer?.cancel();
    _dispatchTimer = null;
    _setSimLinkState(LinkState.disconnected);
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await disconnect();
  }
}

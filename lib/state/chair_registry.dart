import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../protocol/chair_socket.dart';
import '../protocol/messages.dart';
import '../protocol/simulated_chair_socket.dart';
import 'alert_log.dart';
import 'chair.dart';
import 'stopped_monitor.dart';

/// Operating mode separating real ESP32 hardware from phone-only Demo Mode.
enum AppMode {
  hardware('Hardware Mode'),
  demo('Demo Mode');

  const AppMode(this.label);

  final String label;
}

/// Result of attempting to dispatch a chair to a destination marker.
class DispatchResult {
  const DispatchResult({
    required this.success,
    required this.message,
    this.chair,
  });

  final bool success;
  final String message;
  final Chair? chair;
}

/// Factory for creating a [ChairSocket] for a chair.
typedef ChairSocketFactory = ChairSocket Function({
  required String host,
  required int port,
  required void Function(IncomingMessage message) onMessage,
  required void Function(LinkState linkState) onLinkStateChanged,
});

/// Holds all known chairs, active chair selection, WebSocket connections,
/// communication watchdog timers, and the dispatch selection rule.
class ChairRegistry extends ChangeNotifier {
  ChairRegistry({
    ChairSocketFactory? socketFactory,
    this.faultTimeout = AppConstants.applicationFaultTimeout,
    Duration stoppedThreshold = AppConstants.stoppedTooLongNotification,
    DateTime Function()? clock,
  }) : _socketFactory = socketFactory ?? _defaultSocketFactory,
       alertLog = AlertLog(clock: clock) {
    stoppedMonitor = StoppedMonitor(
      threshold: stoppedThreshold,
      onStoppedTooLong: _handleStoppedTooLong,
    );
  }

  static ChairSocket _defaultSocketFactory({
    required String host,
    required int port,
    required void Function(IncomingMessage message) onMessage,
    required void Function(LinkState linkState) onLinkStateChanged,
  }) {
    return ChairSocket(
      host: host,
      port: port,
      onMessage: onMessage,
      onLinkStateChanged: onLinkStateChanged,
    );
  }

  final ChairSocketFactory _socketFactory;
  final Duration faultTimeout;

  final List<Chair> _chairs = [];
  final Map<String, ChairSocket> _sockets = {};
  final Map<String, Timer> _watchdogTimers = {};
  AppMode _mode = AppMode.hardware;
  String? _activeHardwareChairId;
  String? _activeDemoChairId;
  bool _disposed = false;

  late final AlertLog alertLog;
  late final StoppedMonitor stoppedMonitor;
  String? lastStoppedNotification;
  String? lastArrivalMessage;

  AppMode get mode => _mode;

  bool get isDemoMode => _mode == AppMode.demo;

  /// Chairs belonging to the current [mode] (hardware and demo never mix).
  List<Chair> get chairs => List.unmodifiable(
        _chairs.where((c) => c.isSimulated == isDemoMode),
      );

  Chair? get activeChair {
    final activeId = isDemoMode ? _activeDemoChairId : _activeHardwareChairId;
    if (activeId == null) return null;
    for (final chair in chairs) {
      if (chair.id == activeId) {
        return chair;
      }
    }
    return null;
  }

  /// Switches between [AppMode.hardware] and [AppMode.demo].
  void setMode(AppMode nextMode) {
    if (_mode == nextMode) return;
    _mode = nextMode;
    notifyListeners();
  }

  Chair? _findChair(String chairId) {
    for (final chair in _chairs) {
      if (chair.id == chairId) return chair;
    }
    return null;
  }

  /// Adds a chair (starting at `(0, 0)` by default per D2) and selects it if
  /// no chair is currently active in its mode.
  void addChair(Chair chair) {
    _chairs.add(chair);
    if (chair.isSimulated) {
      _activeDemoChairId ??= chair.id;
    } else {
      _activeHardwareChairId ??= chair.id;
    }
    notifyListeners();
  }

  /// Convenience helper for adding a phone-only simulated chair in Demo Mode.
  Chair addSimulatedChair({
    String? id,
    String? name,
    int initialBattery = 87,
    int initialDistanceCm = 120,
  }) {
    final demoCount = _chairs.where((c) => c.isSimulated).length + 1;
    final chairId =
        (id != null && id.trim().isNotEmpty)
            ? id.trim()
            : 'demo_${demoCount}_${DateTime.now().microsecondsSinceEpoch}';
    final chairName =
        (name != null && name.trim().isNotEmpty)
            ? name.trim()
            : 'Demo Chair $demoCount';
    final chair = Chair(
      id: chairId,
      name: chairName,
      host: 'demo.local',
      port: 0,
      isSimulated: true,
      state: ChairState.idle,
      batteryPercent: initialBattery,
      distanceCm: initialDistanceCm,
    );
    addChair(chair);
    return chair;
  }

  /// Removes a chair, disconnecting its socket and cancelling its watchdog.
  Future<void> removeChair(String chairId) async {
    _cancelWatchdog(chairId);
    stoppedMonitor.removeChair(chairId);
    alertLog.clearChair(chairId);
    final socket = _sockets.remove(chairId);
    if (socket != null) {
      await socket.dispose();
    }
    _chairs.removeWhere((c) => c.id == chairId);
    if (_activeHardwareChairId == chairId) {
      final hw = _chairs.where((c) => !c.isSimulated);
      _activeHardwareChairId = hw.isNotEmpty ? hw.first.id : null;
    }
    if (_activeDemoChairId == chairId) {
      final demo = _chairs.where((c) => c.isSimulated);
      _activeDemoChairId = demo.isNotEmpty ? demo.first.id : null;
    }
    notifyListeners();
  }

  /// Sets the active chair by [chairId] within its mode.
  void selectActiveChair(String chairId) {
    final chair = _findChair(chairId);
    if (chair == null) return;
    if (chair.isSimulated) {
      _activeDemoChairId = chairId;
    } else {
      _activeHardwareChairId = chairId;
    }
    notifyListeners();
  }

  /// Updates a chair's editable `(x, y)` coordinates in centimetres (D2).
  void updateChairPosition(String chairId, int x, int y) {
    final chair = _findChair(chairId);
    if (chair == null) return;
    chair.x = x;
    chair.y = y;
    notifyListeners();
  }

  /// Connects to the chair with [chairId] over WebSocket and starts the
  /// application-side communication watchdog.
  Future<void> connectChair(String chairId) async {
    final chair = _findChair(chairId);
    if (chair == null) return;

    var socket = _sockets[chairId];
    if (socket == null) {
      if (chair.isSimulated) {
        socket = SimulatedChairSocket(
          initialBattery: chair.batteryPercent ?? 87,
          initialDistanceCm: chair.distanceCm ?? 120,
          onMessage: (msg) => applyMessage(chairId, msg),
          onLinkStateChanged: (state) => _onLinkStateChanged(chairId, state),
        );
      } else {
        socket = _socketFactory(
          host: chair.host,
          port: chair.port,
          onMessage: (msg) => applyMessage(chairId, msg),
          onLinkStateChanged: (state) => _onLinkStateChanged(chairId, state),
        );
      }
      _sockets[chairId] = socket;
    }

    await socket.connect();
    _resetWatchdog(chairId);
  }

  /// Disconnects the chair with [chairId] and cancels its watchdog timer.
  Future<void> disconnectChair(String chairId) async {
    _cancelWatchdog(chairId);
    stoppedMonitor.onDisconnect(chairId);
    final socket = _sockets[chairId];
    if (socket != null) {
      await socket.disconnect();
    }
    final chair = _findChair(chairId);
    if (chair != null) {
      chair.linkState = LinkState.disconnected;
      chair.communicationFault = false;
      notifyListeners();
    }
  }

  void _onLinkStateChanged(String chairId, LinkState linkState) {
    if (_disposed) return;
    final chair = _findChair(chairId);
    if (chair == null) return;
    chair.linkState = linkState;
    if (linkState == LinkState.disconnected) {
      _cancelWatchdog(chairId);
    }
    notifyListeners();
  }

  void _resetWatchdog(String chairId) {
    _watchdogTimers[chairId]?.cancel();
    _watchdogTimers[chairId] = Timer(faultTimeout, () {
      final chair = _findChair(chairId);
      if (chair == null) return;
      chair.communicationFault = true;
      chair.state = ChairState.fault;
      chair.lastWarning = 'Communication timeout (no status for 3 s)';
      stoppedMonitor.onDisconnect(chairId);
      notifyListeners();
    });
  }

  void _handleStoppedTooLong(String chairId) {
    final chair = _findChair(chairId);
    if (chair == null) return;
    lastStoppedNotification =
        '${chair.name} has been stopped (${chair.state.wireValue}) for over 30 s';
    notifyListeners();
  }

  void clearStoppedNotification() {
    if (lastStoppedNotification == null) return;
    lastStoppedNotification = null;
    notifyListeners();
  }

  void _cancelWatchdog(String chairId) {
    _watchdogTimers.remove(chairId)?.cancel();
  }

  /// Triggers a simulated alert on a Demo Mode chair.
  void triggerSimulatedAlert(String chairId, AlertType type) {
    final socket = _sockets[chairId];
    if (socket is SimulatedChairSocket) {
      socket.triggerAlert(type);
    }
  }

  /// Sends a drive command to [chairId]. Stop takes priority and is sent
  /// whenever a connection exists.
  bool sendDriveCommand(String chairId, DriveDirection direction) {
    if (direction == DriveDirection.stop) {
      return sendStopCommand(chairId);
    }
    final socket = _sockets[chairId];
    if (socket == null) return false;
    final sent = socket.sendDrive(direction);
    if (sent) {
      stoppedMonitor.onDriveCommand(chairId);
    }
    return sent;
  }

  /// Sends `CMD:S` to [chairId] whenever a connection exists.
  bool sendStopCommand(String chairId) {
    final socket = _sockets[chairId];
    if (socket == null) return false;
    return socket.sendStop();
  }

  /// Applies a parsed [IncomingMessage] to the chair with [chairId].
  void applyMessage(String chairId, IncomingMessage message) {
    final target = _findChair(chairId);
    if (target == null) return;

    switch (message) {
      case StatusMessage():
        if (target.communicationFault) {
          target.communicationFault = false;
        }
        target.distanceCm = message.distanceCm;
        target.speedMps = message.speedMps;
        target.state = message.state;
        target.batteryPercent = message.batteryPercent;
        if (message.warnings.isNotEmpty) {
          target.lastWarning = message.warnings.last;
        }
        _resetWatchdog(chairId);
        stoppedMonitor.onStatus(chairId, message.state);
      case AlertMessage():
        target.lastWarning = message.type.description;
        alertLog.record(chairId, message.type);
      case ArrivedMessage():
        final coords = AppConstants.markerCoordinates[message.markerId];
        if (coords != null) {
          target.x = coords.x;
          target.y = coords.y;
          lastArrivalMessage =
              '${target.name} arrived at Marker ${message.markerId} (${coords.x}, ${coords.y}) cm';
        }
    }
    notifyListeners();
  }

  /// Selects the nearest [ChairState.idle] chair with battery strictly above
  /// [AppConstants.minBatteryForAutoDispatch] (20%) to [markerId].
  ///
  /// Returns `null` if [markerId] is invalid or no chair qualifies
  /// (Section 4.1, D1, D3).
  Chair? selectChairForDispatch(int markerId) {
    final target = AppConstants.markerCoordinates[markerId];
    if (target == null) return null;

    Chair? bestChair;
    int? bestDistSq;

    for (final chair in chairs) {
      if (chair.state != ChairState.idle) continue;
      final battery = chair.batteryPercent;
      if (battery == null ||
          battery <= AppConstants.minBatteryForAutoDispatch) {
        continue;
      }

      final distSq = chair.squaredDistanceTo(target);
      if (bestDistSq == null || distSq < bestDistSq) {
        bestDistSq = distSq;
        bestChair = chair;
      }
    }

    return bestChair;
  }

  /// Dispatches the nearest eligible `IDLE` chair with battery > 20% to
  /// [markerId] by sending `DISPATCH:x,y`.
  DispatchResult dispatchToMarker(int markerId) {
    final target = AppConstants.markerCoordinates[markerId];
    if (target == null) {
      return const DispatchResult(
        success: false,
        message: 'Invalid destination marker.',
      );
    }

    final chair = selectChairForDispatch(markerId);
    if (chair == null) {
      return const DispatchResult(
        success: false,
        message: 'No chair available',
      );
    }

    final socket = _sockets[chair.id];
    if (socket == null || socket.linkState != LinkState.connected) {
      return DispatchResult(
        success: false,
        chair: chair,
        message: '${chair.name} is not connected.',
      );
    }

    final sent = socket.sendDispatch(target.x, target.y);
    if (!sent) {
      return DispatchResult(
        success: false,
        chair: chair,
        message: 'Failed to send dispatch command to ${chair.name}.',
      );
    }

    return DispatchResult(
      success: true,
      chair: chair,
      message:
          'Dispatched ${chair.name} to Marker $markerId (${target.x}, ${target.y}) cm.',
    );
  }

  @override
  void dispose() {
    _disposed = true;
    stoppedMonitor.dispose();
    for (final timer in _watchdogTimers.values) {
      timer.cancel();
    }
    _watchdogTimers.clear();
    for (final socket in _sockets.values) {
      unawaited(socket.dispose());
    }
    _sockets.clear();
    super.dispose();
  }
}

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../protocol/chair_socket.dart';
import '../protocol/messages.dart';
import 'chair.dart';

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
  }) : _socketFactory = socketFactory ?? _defaultSocketFactory;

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
  String? _activeChairId;
  bool _disposed = false;

  List<Chair> get chairs => List.unmodifiable(_chairs);

  Chair? get activeChair {
    if (_activeChairId == null) return null;
    for (final chair in _chairs) {
      if (chair.id == _activeChairId) {
        return chair;
      }
    }
    return null;
  }

  Chair? _findChair(String chairId) {
    for (final chair in _chairs) {
      if (chair.id == chairId) return chair;
    }
    return null;
  }

  /// Adds a chair (starting at `(0, 0)` by default per D2) and selects it if
  /// no chair is currently active.
  void addChair(Chair chair) {
    _chairs.add(chair);
    _activeChairId ??= chair.id;
    notifyListeners();
  }

  /// Removes a chair, disconnecting its socket and cancelling its watchdog.
  Future<void> removeChair(String chairId) async {
    _cancelWatchdog(chairId);
    final socket = _sockets.remove(chairId);
    if (socket != null) {
      await socket.dispose();
    }
    _chairs.removeWhere((c) => c.id == chairId);
    if (_activeChairId == chairId) {
      _activeChairId = _chairs.isNotEmpty ? _chairs.first.id : null;
    }
    notifyListeners();
  }

  /// Sets the active chair by [chairId].
  void selectActiveChair(String chairId) {
    if (_findChair(chairId) == null) return;
    _activeChairId = chairId;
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
      socket = _socketFactory(
        host: chair.host,
        port: chair.port,
        onMessage: (msg) => applyMessage(chairId, msg),
        onLinkStateChanged: (state) => _onLinkStateChanged(chairId, state),
      );
      _sockets[chairId] = socket;
    }

    await socket.connect();
    _resetWatchdog(chairId);
  }

  /// Disconnects the chair with [chairId] and cancels its watchdog timer.
  Future<void> disconnectChair(String chairId) async {
    _cancelWatchdog(chairId);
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
      notifyListeners();
    });
  }

  void _cancelWatchdog(String chairId) {
    _watchdogTimers.remove(chairId)?.cancel();
  }

  /// Sends a drive command to [chairId]. Stop takes priority and is sent
  /// whenever a connection exists.
  bool sendDriveCommand(String chairId, DriveDirection direction) {
    if (direction == DriveDirection.stop) {
      return sendStopCommand(chairId);
    }
    final socket = _sockets[chairId];
    if (socket == null) return false;
    return socket.sendDrive(direction);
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
      case AlertMessage():
        target.lastWarning = message.type.description;
      case ArrivedMessage():
        final coords = AppConstants.markerCoordinates[message.markerId];
        if (coords != null) {
          target.x = coords.x;
          target.y = coords.y;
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

    for (final chair in _chairs) {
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

  @override
  void dispose() {
    _disposed = true;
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

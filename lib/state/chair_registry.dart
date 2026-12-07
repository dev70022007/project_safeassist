import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../protocol/messages.dart';
import 'chair.dart';

/// Holds all known chairs, the active chair selection, and the dispatch rule.
class ChairRegistry extends ChangeNotifier {
  final List<Chair> _chairs = [];
  String? _activeChairId;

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

  /// Adds a chair (starting at `(0, 0)` by default per D2) and selects it if
  /// no chair is currently active.
  void addChair(Chair chair) {
    _chairs.add(chair);
    _activeChairId ??= chair.id;
    notifyListeners();
  }

  /// Sets the active chair by [chairId].
  void selectActiveChair(String chairId) {
    final exists = _chairs.any((c) => c.id == chairId);
    if (!exists) return;
    _activeChairId = chairId;
    notifyListeners();
  }

  /// Updates a chair's editable `(x, y)` coordinates in centimetres (D2).
  void updateChairPosition(String chairId, int x, int y) {
    for (final chair in _chairs) {
      if (chair.id == chairId) {
        chair.x = x;
        chair.y = y;
        notifyListeners();
        return;
      }
    }
  }

  /// Applies a parsed [IncomingMessage] to the chair with [chairId].
  void applyMessage(String chairId, IncomingMessage message) {
    Chair? target;
    for (final chair in _chairs) {
      if (chair.id == chairId) {
        target = chair;
        break;
      }
    }
    if (target == null) return;

    switch (message) {
      case StatusMessage():
        target.distanceCm = message.distanceCm;
        target.speedMps = message.speedMps;
        target.state = message.state;
        target.batteryPercent = message.batteryPercent;
        if (message.warnings.isNotEmpty) {
          target.lastWarning = message.warnings.last;
        }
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
      if (battery == null || battery <= AppConstants.minBatteryForAutoDispatch) {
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
}

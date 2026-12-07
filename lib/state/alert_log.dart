import '../core/constants.dart';
import '../protocol/messages.dart';

/// A single in-memory alert entry for a chair (Section 4 FR6, FR10).
class AlertEntry {
  const AlertEntry({
    required this.chairId,
    required this.type,
    required this.timestamp,
  });

  final String chairId;
  final AlertType type;
  final DateTime timestamp;
}

/// In-memory per-chair alert history keeping the latest
/// [AppConstants.alertHistorySizePerChair] (100) alerts in reverse time order.
class AlertLog {
  AlertLog({
    this.maxPerChair = AppConstants.alertHistorySizePerChair,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final int maxPerChair;
  final DateTime Function() _clock;
  final Map<String, List<AlertEntry>> _entries = {};

  /// Records [type] for [chairId] at the front of the list (newest first).
  void record(String chairId, AlertType type, {DateTime? timestamp}) {
    final list = _entries.putIfAbsent(chairId, () => []);
    list.insert(
      0,
      AlertEntry(
        chairId: chairId,
        type: type,
        timestamp: timestamp ?? _clock(),
      ),
    );
    if (list.length > maxPerChair) {
      list.removeLast();
    }
  }

  /// Returns an unmodifiable list of alerts for [chairId] in reverse time order.
  List<AlertEntry> alertsForChair(String chairId) {
    return List.unmodifiable(_entries[chairId] ?? const []);
  }

  /// Removes all alerts for [chairId].
  void clearChair(String chairId) {
    _entries.remove(chairId);
  }

  /// Clears all in-memory alert history.
  void clearAll() {
    _entries.clear();
  }
}

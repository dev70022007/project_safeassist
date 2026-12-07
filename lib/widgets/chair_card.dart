import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../state/alert_log.dart';
import '../state/chair.dart';

/// Live telemetry card for a single [Chair] on the Status screen.
class ChairCard extends StatelessWidget {
  const ChairCard({super.key, required this.chair, this.alerts = const []});

  final Chair chair;
  final List<AlertEntry> alerts;

  @override
  Widget build(BuildContext context) {
    final stateVisual = AppTheme.visualForChairState(chair.state);
    final linkVisual = AppTheme.visualForLinkState(chair.linkState);
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    chair.isSimulated
                        ? '${chair.name} (DEMO / SIMULATED)'
                        : chair.name,
                    style: textTheme.titleLarge,
                  ),
                ),
                Row(
                  children: [
                    Icon(
                      linkVisual.icon,
                      color: linkVisual.foregroundColor,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      linkVisual.label,
                      style: textTheme.bodyMedium?.copyWith(
                        color: linkVisual.foregroundColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: stateVisual.backgroundColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    stateVisual.icon,
                    color: stateVisual.foregroundColor,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    stateVisual.label,
                    style: textTheme.labelLarge?.copyWith(
                      color: stateVisual.foregroundColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 24,
              runSpacing: 8,
              children: [
                _MetricItem(
                  label: 'Distance',
                  value: '${chair.distanceDisplay} cm',
                ),
                _MetricItem(label: 'Speed', value: '${chair.speedDisplay} m/s'),
                _MetricItem(label: 'Battery', value: chair.batteryDisplay),
              ],
            ),
            if (chair.communicationFault) ...[
              const SizedBox(height: 10),
              Text(
                'Communication timeout: no status received for 3 s',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppTheme.errorColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ] else if (chair.lastWarning != null) ...[
              const SizedBox(height: 10),
              Text(
                'Warning: ${chair.lastWarning}',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppTheme.warningColor,
                ),
              ),
            ],
            if (alerts.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Recent Alerts (${alerts.length})',
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              for (final entry in alerts.take(5))
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber,
                        size: 18,
                        color: AppTheme.warningColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${entry.type.wireValue}: ${entry.type.description}',
                          style: textTheme.bodyMedium,
                        ),
                      ),
                      Text(
                        _formatTime(entry.timestamp),
                        style: textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF4B5563),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}

class _MetricItem extends StatelessWidget {
  const _MetricItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        Text(value, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}

import 'package:flutter/material.dart';

/// Placeholder Status screen for Milestone M1.
///
/// Live distance, speed, state, battery, warnings, and alert history
/// are wired in M2 and M3.
class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chair Status',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'Live telemetry cards (distance, speed, state, battery, warnings) '
            'and recent alert history will appear here.',
          ),
        ],
      ),
    );
  }
}

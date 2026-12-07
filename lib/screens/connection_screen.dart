import 'package:flutter/material.dart';

/// Placeholder Connection screen for Milestone M1.
///
/// Full chair discovery, address entry, position editing, and WebSocket
/// connect/disconnect controls are implemented in M2.
class ConnectionScreen extends StatelessWidget {
  const ConnectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Connection',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'Add a chair by IP address and port (default 81), edit its '
            'starting position, and manage the active WebSocket link.',
          ),
        ],
      ),
    );
  }
}

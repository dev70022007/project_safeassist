import 'package:flutter/material.dart';

/// Placeholder Control screen for Milestone M1.
///
/// Full hold-to-drive controls and always-visible Stop control are
/// implemented in M2.
class ControlScreen extends StatelessWidget {
  const ControlScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Manual Control',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'Hold-to-drive directional controls (Forward, Reverse, Left, Right) '
            'and an always-visible Stop control will appear here in M2.',
          ),
        ],
      ),
    );
  }
}

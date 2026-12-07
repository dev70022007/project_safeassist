import 'package:flutter/material.dart';

/// Placeholder Dispatch screen for Milestone M1.
///
/// Numbered marker grid (1–9), Dispatch button, and arrival confirmation
/// are implemented in M3.
class DispatchScreen extends StatelessWidget {
  const DispatchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dispatch',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'Select a numbered target marker (1–9) and dispatch the active or '
            'nearest eligible IDLE chair.',
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Always-visible emergency/manual Stop button (`CMD:S`).
///
/// Stays enabled whenever a chair is selected (including during reconnection)
/// and sends `CMD:S` whenever a connection exists (Section 6 NFR1).
class StopButton extends StatelessWidget {
  const StopButton({
    super.key,
    required this.enabled,
    required this.onStop,
  });

  final bool enabled;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 64,
      child: FilledButton.icon(
        onPressed: enabled ? onStop : null,
        style: FilledButton.styleFrom(
          backgroundColor: AppTheme.errorColor,
          foregroundColor: Colors.white,
          minimumSize: const Size(
            AppTheme.minTouchTargetSize,
            AppTheme.minTouchTargetSize,
          ),
        ),
        icon: const Icon(Icons.stop_circle, size: 28),
        label: const Text(
          'STOP (CMD:S)',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

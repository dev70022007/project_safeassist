import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../protocol/messages.dart';

/// Hold-to-drive directional pad (Forward, Reverse, Left, Right).
///
/// Sends the matching drive command once on press and `CMD:S` once on release.
/// Disabled when the chair is disconnected or reconnecting.
class DrivePad extends StatefulWidget {
  const DrivePad({
    super.key,
    required this.enabled,
    required this.onDrive,
    required this.onStop,
  });

  final bool enabled;
  final void Function(DriveDirection direction) onDrive;
  final VoidCallback onStop;

  @override
  State<DrivePad> createState() => _DrivePadState();
}

class _DrivePadState extends State<DrivePad> {
  DriveDirection? _activeDirection;

  void _handleDown(DriveDirection direction) {
    if (!widget.enabled || _activeDirection == direction) return;
    setState(() {
      _activeDirection = direction;
    });
    widget.onDrive(direction);
  }

  void _handleUp(DriveDirection direction) {
    if (_activeDirection != direction) return;
    setState(() {
      _activeDirection = null;
    });
    widget.onStop();
  }

  Widget _buildButton({
    required DriveDirection direction,
    required String label,
    required IconData icon,
  }) {
    final isPressed = _activeDirection == direction;
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: label,
      child: Listener(
        onPointerDown: (_) => _handleDown(direction),
        onPointerUp: (_) => _handleUp(direction),
        onPointerCancel: (_) => _handleUp(direction),
        child: SizedBox(
          width: 104,
          height: 84,
          child: FilledButton(
            onPressed: widget.enabled ? () {} : null,
            style: FilledButton.styleFrom(
              backgroundColor: isPressed
                  ? AppTheme.secondaryColor
                  : AppTheme.primaryColor,
              minimumSize: const Size(
                AppTheme.minTouchTargetSize,
                AppTheme.minTouchTargetSize,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 28),
                const SizedBox(height: 4),
                Text(label),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildButton(
          direction: DriveDirection.forward,
          label: 'Forward',
          icon: Icons.arrow_upward,
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildButton(
              direction: DriveDirection.left,
              label: 'Left',
              icon: Icons.arrow_back,
            ),
            const SizedBox(width: 24),
            _buildButton(
              direction: DriveDirection.right,
              label: 'Right',
              icon: Icons.arrow_forward,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildButton(
          direction: DriveDirection.backward,
          label: 'Reverse',
          icon: Icons.arrow_downward,
        ),
      ],
    );
  }
}

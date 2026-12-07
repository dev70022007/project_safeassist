import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../state/chair_registry.dart';
import '../widgets/drive_pad.dart';
import '../widgets/stop_button.dart';

/// Manual Control screen with hold-to-drive directional pad and always-visible Stop.
class ControlScreen extends StatelessWidget {
  const ControlScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final registry = context.watch<ChairRegistry>();
    final activeChair = registry.activeChair;
    final canDrive =
        activeChair != null && activeChair.linkState == LinkState.connected;
    final canStop = activeChair != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            'Manual Control',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            canDrive
                ? 'Hold a direction to drive. Release to send Stop.'
                : 'Drive controls disabled until the active chair is Connected.',
          ),
          const SizedBox(height: 20),
          DrivePad(
            enabled: canDrive,
            onDrive: (direction) {
              if (activeChair != null) {
                registry.sendDriveCommand(activeChair.id, direction);
              }
            },
            onStop: () {
              if (activeChair != null) {
                registry.sendStopCommand(activeChair.id);
              }
            },
          ),
          const SizedBox(height: 24),
          StopButton(
            enabled: canStop,
            onStop: () {
              if (activeChair != null) {
                registry.sendStopCommand(activeChair.id);
              }
            },
          ),
        ],
      ),
    );
  }
}

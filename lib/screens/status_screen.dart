import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/chair_registry.dart';
import '../widgets/chair_card.dart';

/// Live Status screen displaying telemetry cards for all known chairs.
class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final registry = context.watch<ChairRegistry>();
    final chairs = registry.chairs;

    if (chairs.isEmpty) {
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
              'No chairs added. Add and connect a chair on the Connect tab.',
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: chairs.length,
      itemBuilder: (context, index) {
        final chair = chairs[index];
        return ChairCard(
          chair: chair,
          alerts: registry.alertLog.alertsForChair(chair.id),
        );
      },
    );
  }
}

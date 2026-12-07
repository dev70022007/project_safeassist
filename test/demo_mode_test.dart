import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:safeassist/core/constants.dart';
import 'package:safeassist/core/theme.dart';
import 'package:safeassist/protocol/messages.dart';
import 'package:safeassist/screens/connection_screen.dart';
import 'package:safeassist/state/chair.dart';
import 'package:safeassist/state/chair_registry.dart';

void main() {
  group('Phone-only Demo Mode (Multi-Chair)', () {
    test('creates, switches, and removes multiple independent simulated chairs',
        () async {
      final registry = ChairRegistry();
      addTearDown(registry.dispose);

      // Hardware chair added in Hardware Mode.
      final hwChair = Chair(
        id: 'hw-1',
        name: 'Real ESP32',
        host: '192.0.2.50',
        port: 81,
      );
      registry.addChair(hwChair);
      expect(registry.chairs.map((c) => c.id), ['hw-1']);

      // Switch to Demo Mode: hardware chair is isolated.
      registry.setMode(AppMode.demo);
      expect(registry.chairs, isEmpty);
      expect(registry.activeChair, isNull);

      // Add two simulated chairs with different initial telemetry.
      final sim1 = registry.addSimulatedChair(
        id: 'sim-1',
        name: 'Sim Alpha',
        initialBattery: 90,
        initialDistanceCm: 150,
      );
      final sim2 = registry.addSimulatedChair(
        id: 'sim-2',
        name: 'Sim Beta',
        initialBattery: 45,
        initialDistanceCm: 80,
      );

      expect(registry.chairs, hasLength(2));
      expect(registry.activeChair?.id, 'sim-1');

      await registry.connectChair('sim-1');
      await registry.connectChair('sim-2');
      expect(sim1.linkState, LinkState.connected);
      expect(sim2.linkState, LinkState.connected);
      expect(hwChair.linkState, LinkState.disconnected);

      // Drive sim-1 forward; sim-2 remains IDLE.
      expect(registry.sendDriveCommand('sim-1', DriveDirection.forward), isTrue);
      expect(sim1.state, ChairState.moving);
      expect(sim2.state, ChairState.idle);

      // Stop sim-1.
      expect(registry.sendStopCommand('sim-1'), isTrue);
      expect(sim1.state, ChairState.idle);

      // Independent alerts.
      registry.triggerSimulatedAlert('sim-1', AlertType.movingObj);
      expect(registry.alertLog.alertsForChair('sim-1'), hasLength(1));
      expect(registry.alertLog.alertsForChair('sim-2'), isEmpty);
      expect(registry.alertLog.alertsForChair('hw-1'), isEmpty);

      // Switch active chair to sim-2.
      registry.selectActiveChair('sim-2');
      expect(registry.activeChair?.id, 'sim-2');

      // Dispatch in Demo Mode does not leak to Hardware Mode.
      final result = registry.dispatchToMarker(5);
      expect(result.success, isTrue);
      expect(result.chair?.isSimulated, isTrue);
      expect(hwChair.state, ChairState.unknown);

      // Remove sim-1; sim-2 remains active.
      await registry.removeChair('sim-1');
      expect(registry.chairs.map((c) => c.id), ['sim-2']);
      expect(registry.activeChair?.id, 'sim-2');

      // Switch back to Hardware Mode: hw-1 is untouched.
      registry.setMode(AppMode.hardware);
      expect(registry.chairs.map((c) => c.id), ['hw-1']);
      expect(registry.activeChair?.id, 'hw-1');

      await registry.disconnectChair('sim-2');
    });

    testWidgets('ConnectionScreen switches to Demo Mode and adds a chair',
        (WidgetTester tester) async {
      final registry = ChairRegistry();
      addTearDown(registry.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: registry,
          child: MaterialApp(
            theme: AppTheme.buildTheme(),
            home: const Scaffold(body: ConnectionScreen()),
          ),
        ),
      );

      await tester.tap(find.text('Demo Mode'));
      await tester.pumpAndSettle();

      expect(registry.isDemoMode, isTrue);
      expect(find.text('Add Simulated Chair'), findsAtLeastNWidgets(1));

      await tester.tap(find.text('Add Simulated Chair').last);
      await tester.pumpAndSettle();

      expect(registry.chairs, hasLength(1));
      expect(registry.chairs.first.isSimulated, isTrue);
    });
  });
}

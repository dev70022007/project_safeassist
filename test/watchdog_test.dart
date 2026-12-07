import 'package:flutter_test/flutter_test.dart';
import 'package:safeassist/core/constants.dart';
import 'package:safeassist/protocol/messages.dart';
import 'package:safeassist/state/chair.dart';
import 'package:safeassist/state/chair_registry.dart';

void main() {
  group('Communication watchdog (Section 4 FR9)', () {
    test('marks chair as FAULT after timeout without status', () async {
      final registry = ChairRegistry(
        faultTimeout: const Duration(milliseconds: 50),
      );
      addTearDown(registry.dispose);

      final chair = Chair(
        id: 'c1',
        name: 'Chair 1',
        host: '192.0.2.1',
        state: ChairState.idle,
      );
      registry.addChair(chair);

      // Simulate receiving a status message to start/reset the watchdog.
      registry.applyMessage(
        'c1',
        const StatusMessage(
          distanceCm: 100,
          speedMps: 0.0,
          state: ChairState.idle,
          batteryPercent: 90,
        ),
      );
      expect(chair.communicationFault, isFalse);
      expect(chair.state, ChairState.idle);

      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(chair.communicationFault, isTrue);
      expect(chair.state, ChairState.fault);
    });

    test('clears communication fault when a new valid status arrives',
        () async {
      final registry = ChairRegistry(
        faultTimeout: const Duration(milliseconds: 50),
      );
      addTearDown(registry.dispose);

      final chair = Chair(
        id: 'c1',
        name: 'Chair 1',
        host: '192.0.2.1',
        state: ChairState.idle,
      );
      registry.addChair(chair);

      registry.applyMessage(
        'c1',
        const StatusMessage(
          distanceCm: 100,
          speedMps: 0.0,
          state: ChairState.idle,
          batteryPercent: 90,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(chair.communicationFault, isTrue);
      expect(chair.state, ChairState.fault);

      registry.applyMessage(
        'c1',
        const StatusMessage(
          distanceCm: 80,
          speedMps: 0.5,
          state: ChairState.moving,
          batteryPercent: 88,
        ),
      );
      expect(chair.communicationFault, isFalse);
      expect(chair.state, ChairState.moving);
      expect(chair.distanceCm, 80);
    });
  });
}

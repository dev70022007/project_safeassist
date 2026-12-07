import 'package:flutter_test/flutter_test.dart';
import 'package:safeassist/core/constants.dart';
import 'package:safeassist/protocol/messages.dart';
import 'package:safeassist/state/chair.dart';
import 'package:safeassist/state/chair_registry.dart';

void main() {
  group('Marker coordinates (D3)', () {
    test('computes marker 1..9 coordinates using grid formula', () {
      expect(
        AppConstants.markerCoordinates[1],
        const MarkerCoordinates(0, 0),
      );
      expect(
        AppConstants.markerCoordinates[3],
        const MarkerCoordinates(200, 0),
      );
      expect(
        AppConstants.markerCoordinates[5],
        const MarkerCoordinates(100, 100),
      );
      expect(
        AppConstants.markerCoordinates[9],
        const MarkerCoordinates(200, 200),
      );
    });
  });

  group('Dispatch selection rule (Section 4.1 & D1-D3)', () {
    test('selects nearest IDLE chair with battery strictly above 20%', () {
      final registry = ChairRegistry();
      // Marker 5 is at (100, 100).
      registry.addChair(
        Chair(
          id: 'c1',
          name: 'Chair 1',
          host: '192.0.2.1',
          x: 0,
          y: 0,
          state: ChairState.idle,
          batteryPercent: 80,
        ),
      );
      registry.addChair(
        Chair(
          id: 'c2',
          name: 'Chair 2',
          host: '192.0.2.2',
          x: 110,
          y: 100,
          state: ChairState.idle,
          batteryPercent: 21,
        ),
      );

      final selected = registry.selectChairForDispatch(5);
      expect(selected?.id, 'c2');
    });

    test('skips chairs that are not IDLE or have battery <= 20%', () {
      final registry = ChairRegistry();
      // Marker 1 is at (0, 0).
      registry.addChair(
        Chair(
          id: 'moving',
          name: 'Moving Chair',
          host: '192.0.2.1',
          x: 0,
          y: 0,
          state: ChairState.moving,
          batteryPercent: 90,
        ),
      );
      registry.addChair(
        Chair(
          id: 'low_exact_20',
          name: 'Low Battery Chair',
          host: '192.0.2.2',
          x: 0,
          y: 0,
          state: ChairState.idle,
          batteryPercent: 20,
        ),
      );
      registry.addChair(
        Chair(
          id: 'unknown_battery',
          name: 'Unknown Battery Chair',
          host: '192.0.2.3',
          x: 0,
          y: 0,
          state: ChairState.idle,
          batteryPercent: null,
        ),
      );
      registry.addChair(
        Chair(
          id: 'eligible',
          name: 'Eligible Chair',
          host: '192.0.2.4',
          x: 200,
          y: 200,
          state: ChairState.idle,
          batteryPercent: 50,
        ),
      );

      final selected = registry.selectChairForDispatch(1);
      expect(selected?.id, 'eligible');
    });

    test('returns null when no chair qualifies or marker is invalid', () {
      final registry = ChairRegistry();
      registry.addChair(
        Chair(
          id: 'fault',
          name: 'Fault Chair',
          host: '192.0.2.1',
          state: ChairState.fault,
          batteryPercent: 95,
        ),
      );

      expect(registry.selectChairForDispatch(1), isNull);
      expect(registry.selectChairForDispatch(0), isNull);
      expect(registry.selectChairForDispatch(10), isNull);
    });

    test('updates chair position on ARRIVED:id and uses it for dispatch', () {
      final registry = ChairRegistry();
      registry.addChair(
        Chair(
          id: 'c1',
          name: 'Chair 1',
          host: '192.0.2.1',
          x: 0,
          y: 0,
          state: ChairState.idle,
          batteryPercent: 80,
        ),
      );
      registry.addChair(
        Chair(
          id: 'c2',
          name: 'Chair 2',
          host: '192.0.2.2',
          x: 100,
          y: 100,
          state: ChairState.idle,
          batteryPercent: 80,
        ),
      );

      // Chair 1 arrives at marker 9 (200, 200), making it closer to marker 9
      // than Chair 2 at (100, 100).
      registry.applyMessage('c1', const ArrivedMessage(9));
      final c1 = registry.chairs.firstWhere((c) => c.id == 'c1');
      expect(c1.x, 200);
      expect(c1.y, 200);

      final selected = registry.selectChairForDispatch(9);
      expect(selected?.id, 'c1');
    });
  });
}

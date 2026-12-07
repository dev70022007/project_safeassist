import 'package:flutter_test/flutter_test.dart';
import 'package:safeassist/core/constants.dart';
import 'package:safeassist/protocol/messages.dart';
import 'package:safeassist/protocol/parser.dart';

void main() {
  group('ProtocolParser', () {
    late List<String> logs;
    late ProtocolParser parser;

    setUp(() {
      logs = [];
      parser = ProtocolParser(onLog: logs.add);
    });

    test('parses valid ST message with all fields in order', () {
      final msg = parser.parse('ST:D=45,V=0.2,S=MOVING,B=87');
      expect(msg, isA<StatusMessage>());
      final status = msg! as StatusMessage;
      expect(status.distanceCm, 45);
      expect(status.speedMps, closeTo(0.2, 1e-9));
      expect(status.state, ChairState.moving);
      expect(status.batteryPercent, 87);
      expect(status.warnings, isEmpty);
      expect(logs, isEmpty);
    });

    test('treats D=-1 as no valid reading (null) without warning', () {
      final msg = parser.parse('ST:D=-1,V=0.00,S=IDLE,B=100');
      expect(msg, isA<StatusMessage>());
      final status = msg! as StatusMessage;
      expect(status.distanceCm, isNull);
      expect(status.speedMps, 0.0);
      expect(status.state, ChairState.idle);
      expect(status.batteryPercent, 100);
      expect(status.warnings, isEmpty);
      expect(logs, isEmpty);
    });

    test('accepts boundary values for D, V, B and all listed states', () {
      for (final state in [
        ChairState.idle,
        ChairState.moving,
        ChairState.slowing,
        ChairState.stoppedStatic,
        ChairState.estop,
        ChairState.dispatch,
        ChairState.fault,
      ]) {
        final msg = parser.parse(
          'ST:D=400,V=2.00,S=${state.wireValue},B=0',
        );
        expect(msg, isA<StatusMessage>());
        final status = msg! as StatusMessage;
        expect(status.distanceCm, 400);
        expect(status.speedMps, 2.0);
        expect(status.state, state);
        expect(status.batteryPercent, 0);
      }
      expect(logs, isEmpty);
    });

    test('ignores out-of-range fields and logs warning while applying rest',
        () {
      final msg = parser.parse('ST:D=401,V=2.01,S=IDLE,B=101');
      expect(msg, isA<StatusMessage>());
      final status = msg! as StatusMessage;
      expect(status.distanceCm, isNull);
      expect(status.speedMps, isNull);
      expect(status.state, ChairState.idle);
      expect(status.batteryPercent, isNull);
      expect(status.warnings, hasLength(3));
      expect(logs, hasLength(3));
    });

    test('ignores negative out-of-range D<-1, V<0, B<0 and dash placeholders',
        () {
      final msg = parser.parse('ST:D=-2,V=-0.1,S=MOVING,B=-1');
      expect(msg, isA<StatusMessage>());
      final status = msg! as StatusMessage;
      expect(status.distanceCm, isNull);
      expect(status.speedMps, isNull);
      expect(status.state, ChairState.moving);
      expect(status.batteryPercent, isNull);
      expect(logs, hasLength(3));

      logs.clear();
      final dashMsg = parser.parse('ST:D=-,V=0.5,S=IDLE,B=50');
      expect(dashMsg, isA<StatusMessage>());
      final dashStatus = dashMsg! as StatusMessage;
      expect(dashStatus.distanceCm, isNull);
      expect(dashStatus.speedMps, 0.5);
      expect(dashStatus.state, ChairState.idle);
      expect(dashStatus.batteryPercent, 50);
      expect(logs, hasLength(1));
    });

    test('maps unrecognised S value to UNKNOWN with warning and keeps D, V, B',
        () {
      final msg = parser.parse('ST:D=120,V=0.8,S=TURBO,B=64');
      expect(msg, isA<StatusMessage>());
      final status = msg! as StatusMessage;
      expect(status.distanceCm, 120);
      expect(status.speedMps, closeTo(0.8, 1e-9));
      expect(status.state, ChairState.unknown);
      expect(status.batteryPercent, 64);
      expect(status.warnings, hasLength(1));
      expect(logs, hasLength(1));
    });

    test('ignores ST messages with wrong field count or wrong field order', () {
      expect(parser.parse('ST:D=10,V=0.5,S=IDLE'), isNull);
      expect(parser.parse('ST:V=0.5,D=10,S=IDLE,B=50'), isNull);
      expect(parser.parse('ST:D=10,V=0.5,S=IDLE,B=50,X=1'), isNull);
      expect(logs, hasLength(3));
    });

    test('parses valid ALERT messages and rejects unknown alerts', () {
      expect(
        (parser.parse('ALERT:MOVING_OBJ')! as AlertMessage).type,
        AlertType.movingObj,
      );
      expect(
        (parser.parse('ALERT:ESTOP')! as AlertMessage).type,
        AlertType.estop,
      );
      expect(
        (parser.parse('ALERT:FAULT')! as AlertMessage).type,
        AlertType.fault,
      );
      expect(parser.parse('ALERT:OTHER'), isNull);
      expect(logs, hasLength(1));
    });

    test('parses valid ARRIVED:1..9 and rejects out-of-range or non-int ids',
        () {
      for (int id = 1; id <= 9; id++) {
        final msg = parser.parse('ARRIVED:$id');
        expect(msg, isA<ArrivedMessage>());
        expect((msg! as ArrivedMessage).markerId, id);
      }
      expect(parser.parse('ARRIVED:0'), isNull);
      expect(parser.parse('ARRIVED:10'), isNull);
      expect(parser.parse('ARRIVED:abc'), isNull);
      expect(logs, hasLength(3));
    });

    test('ignores empty, multiline, and unrecognised messages without throwing',
        () {
      expect(parser.parse(''), isNull);
      expect(parser.parse('ST:D=10,V=0.5,S=IDLE,B=50\n'), isNull);
      expect(parser.parse('HELLO:WORLD'), isNull);
      expect(logs, hasLength(3));
    });
  });
}

import 'dart:async';

// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:safeassist/core/constants.dart';
import 'package:safeassist/core/theme.dart';
import 'package:safeassist/protocol/chair_socket.dart';
import 'package:safeassist/protocol/messages.dart';
import 'package:safeassist/screens/dispatch_screen.dart';
import 'package:safeassist/state/alert_log.dart';
import 'package:safeassist/state/chair.dart';
import 'package:safeassist/state/chair_registry.dart';
import 'package:safeassist/state/stopped_monitor.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _FakeSink implements WebSocketSink {
  _FakeSink(this.sent, this._onClose);

  final List<String> sent;
  final Future<void> Function() _onClose;

  @override
  void add(dynamic data) {
    if (data is String) sent.add(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<dynamic> addStream(Stream<dynamic> stream) async {}

  @override
  Future<dynamic> close([int? closeCode, String? closeReason]) => _onClose();

  @override
  Future<dynamic> get done => Future<void>.value();
}

class _FakeChannel extends Fake implements WebSocketChannel {
  _FakeChannel() {
    _sink = _FakeSink(sentMessages, () async {
      if (!_incoming.isClosed) await _incoming.close();
    });
  }

  final StreamController<dynamic> _incoming = StreamController<dynamic>();
  final List<String> sentMessages = [];
  late final _FakeSink _sink;

  @override
  Future<void> get ready => Future<void>.value();

  @override
  WebSocketSink get sink => _sink;

  @override
  Stream<dynamic> get stream => _incoming.stream;
}

void main() {
  group('AlertLog (M3)', () {
    test('records alerts newest-first with timestamps and caps at 100', () {
      var now = DateTime(2026, 12, 7, 10, 0, 0);
      final log = AlertLog(clock: () => now);

      for (int i = 0; i < 105; i++) {
        now = now.add(const Duration(seconds: 1));
        log.record('c1', AlertType.movingObj);
      }

      final alerts = log.alertsForChair('c1');
      expect(alerts, hasLength(100));
      expect(alerts.first.timestamp, DateTime(2026, 12, 7, 10, 1, 45));
      expect(alerts.last.timestamp, DateTime(2026, 12, 7, 10, 0, 6));
    });

    test('clears alert history when owning chair is removed', () async {
      final registry = ChairRegistry();
      addTearDown(registry.dispose);

      registry.addChair(Chair(id: 'c1', name: 'Chair 1', host: '192.0.2.1'));
      registry.applyMessage('c1', const AlertMessage(AlertType.estop));
      expect(registry.alertLog.alertsForChair('c1'), hasLength(1));

      await registry.removeChair('c1');
      expect(registry.alertLog.alertsForChair('c1'), isEmpty);
    });
  });

  group('StoppedMonitor (M3, 30 s)', () {
    test('notifies at 30 s, not before, and only once per stopped period', () {
      fakeAsync((async) {
        final notifications = <String>[];
        final monitor = StoppedMonitor(onStoppedTooLong: notifications.add);

        monitor.onStatus('c1', ChairState.stoppedStatic);
        async.elapse(const Duration(seconds: 29));
        expect(notifications, isEmpty);

        // Repeated status updates in the same stopped period.
        monitor.onStatus('c1', ChairState.stoppedStatic);
        async.elapse(const Duration(seconds: 1));
        expect(notifications, ['c1']);

        // Still stopped for another 60 s: no duplicate notification.
        monitor.onStatus('c1', ChairState.slowing);
        async.elapse(const Duration(seconds: 60));
        expect(notifications, ['c1']);

        // Leaves stopped state, then enters again -> fresh 30 s notification.
        monitor.onStatus('c1', ChairState.moving);
        monitor.onStatus('c1', ChairState.slowing);
        async.elapse(const Duration(seconds: 30));
        expect(notifications, ['c1', 'c1']);

        monitor.dispose();
      });
    });

    test('resets timer when leaving stopped state or on remove/dispose', () {
      fakeAsync((async) {
        final notifications = <String>[];
        final monitor = StoppedMonitor(onStoppedTooLong: notifications.add);

        monitor.onStatus('c1', ChairState.stoppedStatic);
        async.elapse(const Duration(seconds: 20));
        monitor.onStatus('c1', ChairState.idle);
        async.elapse(const Duration(seconds: 20));
        expect(notifications, isEmpty);

        monitor.onStatus('c1', ChairState.stoppedStatic);
        async.elapse(const Duration(seconds: 10));
        monitor.removeChair('c1');
        async.elapse(const Duration(seconds: 30));
        expect(notifications, isEmpty);

        monitor.dispose();
      });
    });
  });

  group('DispatchScreen & dispatchToMarker (M3)', () {
    testWidgets('dispatches nearest IDLE chair >20% and handles no chair', (
      WidgetTester tester,
    ) async {
      final channel = _FakeChannel();
      final registry = ChairRegistry(
        socketFactory:
            ({
              required host,
              required port,
              required onMessage,
              required onLinkStateChanged,
            }) {
              return ChairSocket(
                host: host,
                port: port,
                onMessage: onMessage,
                onLinkStateChanged: onLinkStateChanged,
                channelFactory: (_) => channel,
              );
            },
      );
      addTearDown(registry.dispose);

      final chair = Chair(
        id: 'c1',
        name: 'Chair 1',
        host: '192.0.2.1',
        state: ChairState.idle,
        batteryPercent: 85,
      );
      registry.addChair(chair);
      await tester.runAsync(() => registry.connectChair('c1'));

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: registry,
          child: MaterialApp(
            theme: AppTheme.buildTheme(),
            home: const Scaffold(body: DispatchScreen()),
          ),
        ),
      );

      // Select Marker 5 (100, 100) and tap Dispatch.
      await tester.tap(find.text('M5'));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Dispatch to Marker 5'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Dispatch to Marker 5'));
      await tester.pump();

      expect(channel.sentMessages, contains('DISPATCH:100,100'));
      expect(
        find.text('Dispatched Chair 1 to Marker 5 (100, 100) cm.'),
        findsOneWidget,
      );

      // Make chair ineligible (battery 20%) -> shows "No chair available".
      chair.batteryPercent = 20;
      await tester.tap(find.text('Dispatch to Marker 5'));
      await tester.pump();
      expect(find.text('No chair available'), findsOneWidget);

      await tester.runAsync(() => registry.disconnectChair('c1'));
    });
  });
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:safeassist/core/constants.dart';
import 'package:safeassist/core/theme.dart';
import 'package:safeassist/protocol/chair_socket.dart';
import 'package:safeassist/protocol/messages.dart';
import 'package:safeassist/screens/control_screen.dart';
import 'package:safeassist/screens/status_screen.dart';
import 'package:safeassist/state/chair.dart';
import 'package:safeassist/state/chair_registry.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _FakeWebSocketSink implements WebSocketSink {
  _FakeWebSocketSink(this.sent, this._onClose);

  final List<String> sent;
  final Future<void> Function() _onClose;

  @override
  void add(dynamic data) {
    if (data is String) {
      sent.add(data);
    }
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

class _FakeWebSocketChannel extends Fake implements WebSocketChannel {
  _FakeWebSocketChannel() {
    _sink = _FakeWebSocketSink(sentMessages, () async {
      if (!_incoming.isClosed) {
        await _incoming.close();
      }
    });
  }

  final StreamController<dynamic> _incoming = StreamController<dynamic>();
  final List<String> sentMessages = [];
  late final _FakeWebSocketSink _sink;

  void pushIncoming(String message) {
    if (!_incoming.isClosed) {
      _incoming.add(message);
    }
  }

  Future<void> simulateRemoteClose() async {
    if (!_incoming.isClosed) {
      await _incoming.close();
    }
  }

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => null;

  @override
  Future<void> get ready => Future<void>.value();

  @override
  WebSocketSink get sink => _sink;

  @override
  Stream<dynamic> get stream => _incoming.stream;
}

void main() {
  group('ChairSocket', () {
    test('connects, sends HEARTBEAT every 300 ms, and disconnects cleanly',
        () async {
      final channel = _FakeWebSocketChannel();
      final states = <LinkState>[];
      final messages = <IncomingMessage>[];

      final socket = ChairSocket(
        host: '192.0.2.10',
        onMessage: messages.add,
        onLinkStateChanged: states.add,
        channelFactory: (_) => channel,
      );
      addTearDown(socket.dispose);

      await socket.connect();
      expect(socket.linkState, LinkState.connected);
      expect(states, [LinkState.connected]);

      await Future<void>.delayed(const Duration(milliseconds: 700));
      final heartbeats =
          channel.sentMessages.where((m) => m == 'HEARTBEAT').length;
      expect(heartbeats, greaterThanOrEqualTo(2));

      await socket.disconnect();
      expect(socket.linkState, LinkState.disconnected);
      expect(states.last, LinkState.disconnected);
    });

    test('blocks drive commands when disconnected and sends CMD:S on stop',
        () async {
      final channel = _FakeWebSocketChannel();
      final socket = ChairSocket(
        host: '192.0.2.10',
        onMessage: (_) {},
        onLinkStateChanged: (_) {},
        channelFactory: (_) => channel,
      );
      addTearDown(socket.dispose);

      // Disconnected: drive blocked.
      expect(socket.sendDrive(DriveDirection.forward), isFalse);
      expect(channel.sentMessages, isEmpty);

      await socket.connect();
      expect(socket.sendDrive(DriveDirection.forward), isTrue);
      expect(socket.sendDrive(DriveDirection.backward), isTrue);
      expect(socket.sendDrive(DriveDirection.left), isTrue);
      expect(socket.sendDrive(DriveDirection.right), isTrue);
      expect(socket.sendStop(), isTrue);

      expect(
        channel.sentMessages,
        containsAllInOrder(['CMD:F', 'CMD:B', 'CMD:L', 'CMD:R', 'CMD:S']),
      );
    });

    test('reconnects automatically after unexpected disconnect', () async {
      final channels = <_FakeWebSocketChannel>[];
      final states = <LinkState>[];

      final socket = ChairSocket(
        host: '192.0.2.10',
        onMessage: (_) {},
        onLinkStateChanged: states.add,
        channelFactory: (_) {
          final ch = _FakeWebSocketChannel();
          channels.add(ch);
          return ch;
        },
      );
      addTearDown(socket.dispose);

      await socket.connect();
      expect(channels, hasLength(1));
      expect(socket.linkState, LinkState.connected);

      await channels.first.simulateRemoteClose();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(socket.linkState, LinkState.reconnecting);

      // First backoff is 1 s.
      await Future<void>.delayed(const Duration(milliseconds: 1150));
      expect(channels, hasLength(2));
      expect(socket.linkState, LinkState.connected);
    });
  });

  group('ControlScreen & StatusScreen widgets', () {
    testWidgets(
        'disables drive when disconnected, enables Stop during reconnecting, '
        'and sends CMD:F then CMD:S on release when connected',
        (WidgetTester tester) async {
      final channel = _FakeWebSocketChannel();
      final registry = ChairRegistry(
        socketFactory: ({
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

      final chair = Chair(id: 'c1', name: 'Chair 1', host: '192.0.2.1');
      registry.addChair(chair);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: registry,
          child: MaterialApp(
            theme: AppTheme.buildTheme(),
            home: const Scaffold(body: ControlScreen()),
          ),
        ),
      );

      // Disconnected: Forward disabled, Stop enabled.
      final forwardFinder = find.widgetWithText(FilledButton, 'Forward');
      final stopFinder = find.widgetWithText(FilledButton, 'STOP (CMD:S)');
      expect(tester.widget<FilledButton>(forwardFinder).onPressed, isNull);
      expect(tester.widget<FilledButton>(stopFinder).onPressed, isNotNull);

      // Reconnecting: Forward disabled, Stop still enabled.
      chair.linkState = LinkState.reconnecting;
      registry.notifyListeners();
      await tester.pump();
      expect(tester.widget<FilledButton>(forwardFinder).onPressed, isNull);
      expect(tester.widget<FilledButton>(stopFinder).onPressed, isNotNull);

      // Connected: hold Forward -> CMD:F, release -> CMD:S.
      await registry.connectChair('c1');
      await tester.pump();
      expect(tester.widget<FilledButton>(forwardFinder).onPressed, isNotNull);

      final gesture =
          await tester.startGesture(tester.getCenter(forwardFinder));
      await tester.pump();
      expect(channel.sentMessages, contains('CMD:F'));

      await gesture.up();
      await tester.pump();
      expect(channel.sentMessages.last, 'CMD:S');

      await tester.runAsync(() => registry.disconnectChair('c1'));
    });

    testWidgets('StatusScreen updates live telemetry and shows -- for invalid',
        (WidgetTester tester) async {
      final channel = _FakeWebSocketChannel();
      final registry = ChairRegistry(
        socketFactory: ({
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

      registry.addChair(Chair(id: 'c1', name: 'Chair 1', host: '192.0.2.1'));
      await registry.connectChair('c1');

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: registry,
          child: MaterialApp(
            theme: AppTheme.buildTheme(),
            home: const Scaffold(body: StatusScreen()),
          ),
        ),
      );

      channel.pushIncoming('ST:D=-1,V=0.50,S=MOVING,B=82');
      await tester.pump();

      expect(find.text('-- cm'), findsOneWidget);
      expect(find.text('0.50 m/s'), findsOneWidget);
      expect(find.text('MOVING'), findsOneWidget);
      expect(find.text('82%'), findsOneWidget);

      await tester.runAsync(() => registry.disconnectChair('c1'));
    });
  });
}

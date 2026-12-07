import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:safeassist/app.dart';
import 'package:safeassist/core/constants.dart';
import 'package:safeassist/core/theme.dart';
import 'package:safeassist/state/chair.dart';
import 'package:safeassist/state/chair_registry.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Full dispatch flow against simulated chair WebSocket server', (
    WidgetTester tester,
  ) async {
    final receivedCommands = <String>[];
    WebSocket? clientSocket;

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final serverSub = server.listen((request) async {
      if (WebSocketTransformer.isUpgradeRequest(request)) {
        final socket = await WebSocketTransformer.upgrade(request);
        clientSocket = socket;
        socket.listen((data) {
          if (data is String && data != 'HEARTBEAT') {
            receivedCommands.add(data);
          }
        });
        socket.add('ST:D=120,V=0.00,S=IDLE,B=87');
      }
    });

    final registry = ChairRegistry();
    addTearDown(() async {
      await registry.disconnectChair('sim-1');
      registry.dispose();
      await clientSocket?.close();
      await serverSub.cancel();
      await server.close(force: true);
    });

    registry.addChair(
      Chair(
        id: 'sim-1',
        name: 'Simulated Chair 1',
        host: InternetAddress.loopbackIPv4.address,
        port: server.port,
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: registry,
        child: MaterialApp(
          theme: AppTheme.buildTheme(),
          home: const MainNavigationShell(),
        ),
      ),
    );

    await tester.runAsync(() => registry.connectChair('sim-1'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();

    expect(registry.activeChair?.linkState, LinkState.connected);
    expect(find.text('Link: Connected'), findsOneWidget);

    // Navigate to Dispatch tab.
    await tester.tap(find.text('Dispatch'));
    await tester.pumpAndSettle();

    // Select Marker 5 (100, 100) and dispatch.
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('M5'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dispatch to Marker 5'));
    await tester.pumpAndSettle();

    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    expect(receivedCommands, contains('DISPATCH:100,100'));

    // Simulated chair sends ARRIVED:5.
    clientSocket?.add('ARRIVED:5');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();

    expect(
      find.text('Simulated Chair 1 arrived at Marker 5 (100, 100) cm'),
      findsOneWidget,
    );
    expect(registry.activeChair?.x, 100);
    expect(registry.activeChair?.y, 100);
  });
}

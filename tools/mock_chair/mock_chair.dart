import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Simulated smart wheelchair WebSocket server for development and demos.
///
/// Sends `ST:D=...,V=...,S=...,B=...` every 500 ms to connected clients,
/// responds to `CMD:*`, `DISPATCH:x,y`, and `HEARTBEAT`, and accepts stdin
/// commands to trigger `ALERT:*` and `ARRIVED:id` messages on request.
Future<void> main(List<String> args) async {
  int port = 81;
  String bindHost = '0.0.0.0';

  for (int i = 0; i < args.length; i++) {
    if (args[i] == '--port' && i + 1 < args.length) {
      port = int.tryParse(args[++i]) ?? port;
    } else if (args[i] == '--host' && i + 1 < args.length) {
      bindHost = args[++i];
    }
  }

  final simulator = MockChairSimulator();
  await simulator.start(bindHost: bindHost, port: port);
}

class MockChairSimulator {
  final Set<WebSocket> _clients = {};
  Timer? _statusTimer;

  int _distanceCm = 120;
  double _speedMps = 0.0;
  String _state = 'IDLE';
  int _batteryPercent = 87;

  Future<void> start({required String bindHost, required int port}) async {
    final server = await HttpServer.bind(bindHost, port);
    stdout.writeln(
      '[SIMULATED CHAIR] WebSocket server listening on ws://$bindHost:$port',
    );
    stdout.writeln(
      'Commands: alert moving | alert estop | alert fault | arrived <1-9> | '
      'state <STATE> | battery <0-100> | quit',
    );

    _statusTimer = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => _broadcastStatus(),
    );

    unawaited(_listenStdin(server));

    await for (final request in server) {
      if (WebSocketTransformer.isUpgradeRequest(request)) {
        final socket = await WebSocketTransformer.upgrade(request);
        _clients.add(socket);
        stdout.writeln(
          '[SIMULATED CHAIR] Client connected (${_clients.length})',
        );
        socket.listen(
          _handleClientMessage,
          onDone: () {
            _clients.remove(socket);
            stdout.writeln(
              '[SIMULATED CHAIR] Client disconnected (${_clients.length})',
            );
          },
          onError: (_) => _clients.remove(socket),
        );
      } else {
        request.response
          ..statusCode = HttpStatus.badRequest
          ..write('WebSocket connections only')
          ..close();
      }
    }
  }

  void _handleClientMessage(dynamic data) {
    if (data is! String) return;
    if (data == 'HEARTBEAT') {
      return;
    }
    stdout.writeln('[SIMULATED CHAIR] Received: $data');
    if (data == 'CMD:S') {
      _speedMps = 0.0;
      _state = 'IDLE';
    } else if (data == 'CMD:F' || data == 'CMD:B') {
      _speedMps = 0.40;
      _state = 'MOVING';
      _distanceCm = (_distanceCm - 5).clamp(0, 400);
    } else if (data == 'CMD:L' || data == 'CMD:R') {
      _speedMps = 0.20;
      _state = 'MOVING';
    } else if (data.startsWith('DISPATCH:')) {
      _speedMps = 0.50;
      _state = 'DISPATCH';
    }
  }

  void _broadcastStatus() {
    if (_state == 'MOVING' || _state == 'DISPATCH') {
      _distanceCm = (_distanceCm - 2).clamp(20, 400);
    }
    final frame =
        'ST:D=$_distanceCm,V=${_speedMps.toStringAsFixed(2)},S=$_state,B=$_batteryPercent';
    _broadcast(frame);
  }

  void sendAlert(String alertType) {
    if (alertType == 'ESTOP') {
      _speedMps = 0.0;
      _state = 'ESTOP';
    } else if (alertType == 'FAULT') {
      _speedMps = 0.0;
      _state = 'FAULT';
    }
    _broadcast('ALERT:$alertType');
  }

  void sendArrived(int markerId) {
    if (markerId < 1 || markerId > 9) {
      stdout.writeln('[SIMULATED CHAIR] Marker id must be 1..9');
      return;
    }
    _speedMps = 0.0;
    _state = 'IDLE';
    _broadcast('ARRIVED:$markerId');
  }

  void _broadcast(String message) {
    for (final client in _clients.toList()) {
      try {
        client.add(message);
      } catch (_) {
        _clients.remove(client);
      }
    }
  }

  Future<void> _listenStdin(HttpServer server) async {
    await for (final line
        in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
      final trimmed = line.trim();
      if (trimmed == 'alert moving') {
        sendAlert('MOVING_OBJ');
      } else if (trimmed == 'alert estop') {
        sendAlert('ESTOP');
      } else if (trimmed == 'alert fault') {
        sendAlert('FAULT');
      } else if (trimmed.startsWith('arrived ')) {
        final id = int.tryParse(trimmed.substring(8).trim());
        if (id != null) {
          sendArrived(id);
        } else {
          stdout.writeln('[SIMULATED CHAIR] Usage: arrived <1-9>');
        }
      } else if (trimmed.startsWith('state ')) {
        final nextState = trimmed.substring(6).trim().toUpperCase();
        _state = nextState;
        if (nextState == 'IDLE' ||
            nextState == 'STOPPED_STATIC' ||
            nextState == 'ESTOP' ||
            nextState == 'FAULT') {
          _speedMps = 0.0;
        }
        stdout.writeln('[SIMULATED CHAIR] State set to $_state');
      } else if (trimmed.startsWith('battery ')) {
        final nextBattery = int.tryParse(trimmed.substring(8).trim());
        if (nextBattery != null && nextBattery >= 0 && nextBattery <= 100) {
          _batteryPercent = nextBattery;
          stdout.writeln('[SIMULATED CHAIR] Battery set to $_batteryPercent%');
        } else {
          stdout.writeln('[SIMULATED CHAIR] Usage: battery <0-100>');
        }
      } else if (trimmed == 'quit') {
        _statusTimer?.cancel();
        for (final client in _clients.toList()) {
          await client.close();
        }
        await server.close();
        exit(0);
      } else if (trimmed.isNotEmpty) {
        stdout.writeln('[SIMULATED CHAIR] Unknown command: $trimmed');
      }
    }
  }
}

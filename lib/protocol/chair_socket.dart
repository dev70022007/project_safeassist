import 'dart:async';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../core/constants.dart';
import 'messages.dart';
import 'parser.dart';

/// Factory for creating a [WebSocketChannel] from a [Uri].
typedef WebSocketChannelFactory = WebSocketChannel Function(Uri uri);

/// Manages a single chair's WebSocket connection, 300 ms heartbeat,
/// stop-priority command sending, and exponential-backoff reconnection.
class ChairSocket {
  ChairSocket({
    required this.host,
    this.port = AppConstants.defaultChairPort,
    required this.onMessage,
    required this.onLinkStateChanged,
    ProtocolParser? parser,
    WebSocketChannelFactory? channelFactory,
  }) : _parser = parser ?? ProtocolParser(),
       _channelFactory = channelFactory ?? WebSocketChannel.connect;

  final String host;
  final int port;
  final void Function(IncomingMessage message) onMessage;
  final void Function(LinkState linkState) onLinkStateChanged;
  final ProtocolParser _parser;
  final WebSocketChannelFactory _channelFactory;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;

  LinkState _linkState = LinkState.disconnected;
  bool _manualDisconnect = false;
  bool _disposed = false;
  int _reconnectAttempt = 0;

  LinkState get linkState => _linkState;
  bool get hasConnection => _channel != null;

  /// Opens the WebSocket connection to `ws://$host:$port`.
  Future<void> connect() async {
    if (_disposed) return;
    _manualDisconnect = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _openChannel();
  }

  Future<void> _openChannel() async {
    if (_disposed || _manualDisconnect) return;

    await _closeChannelOnly();

    try {
      final uri = Uri(scheme: 'ws', host: host, port: port);
      final channel = _channelFactory(uri);
      _channel = channel;

      _subscription = channel.stream.listen(
        _handleIncoming,
        onError: (_) => _handleDisconnect(),
        onDone: _handleDisconnect,
        cancelOnError: true,
      );

      await channel.ready;
      if (_disposed || _manualDisconnect) {
        await _closeChannelOnly();
        return;
      }

      _reconnectAttempt = 0;
      _setLinkState(LinkState.connected);
      _startHeartbeat();
    } catch (_) {
      _handleDisconnect();
    }
  }

  void _handleIncoming(dynamic data) {
    if (data is! String) return;
    final parsed = _parser.parse(data);
    if (parsed != null) {
      onMessage(parsed);
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(AppConstants.heartbeatInterval, (_) {
      if (_linkState == LinkState.connected) {
        _sendWire(const HeartbeatMessage().toWire());
      }
    });
  }

  void _handleDisconnect() {
    if (_disposed || _manualDisconnect) return;

    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    unawaited(_closeChannelOnly());

    _setLinkState(LinkState.reconnecting);
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_disposed || _manualDisconnect) return;
    _reconnectTimer?.cancel();

    final backoff = AppConstants.reconnectBackoff;
    final index = _reconnectAttempt < backoff.length
        ? _reconnectAttempt
        : backoff.length - 1;
    final delay = backoff[index];
    _reconnectAttempt++;

    _reconnectTimer = Timer(delay, () {
      if (!_disposed && !_manualDisconnect) {
        unawaited(_openChannel());
      }
    });
  }

  /// Sends a drive command.
  ///
  /// - `CMD:S` is delegated to [sendStop] (which sends whenever a connection exists).
  /// - Movement commands (`F`, `B`, `L`, `R`) are only sent when [linkState] is
  ///   [LinkState.connected].
  bool sendDrive(DriveDirection direction) {
    if (direction == DriveDirection.stop) {
      return sendStop();
    }
    if (_linkState != LinkState.connected || _channel == null) {
      return false;
    }
    return _sendWire(DriveCommandMessage(direction).toWire());
  }

  /// Sends `DISPATCH:x,y` when [linkState] is [LinkState.connected].
  bool sendDispatch(int x, int y) {
    if (_linkState != LinkState.connected || _channel == null) {
      return false;
    }
    return _sendWire(DispatchCommandMessage(x, y).toWire());
  }

  /// Sends `CMD:S` whenever a WebSocket connection exists, including during
  /// reconnection if a channel is open.
  bool sendStop() {
    if (_channel == null) return false;
    return _sendWire(const DriveCommandMessage(DriveDirection.stop).toWire());
  }

  bool _sendWire(String wire) {
    final channel = _channel;
    if (channel == null) return false;
    try {
      channel.sink.add(wire);
      return true;
    } catch (_) {
      return false;
    }
  }

  void _setLinkState(LinkState next) {
    if (_linkState == next) return;
    _linkState = next;
    onLinkStateChanged(next);
  }

  Future<void> _closeChannelOnly() async {
    await _subscription?.cancel();
    _subscription = null;
    try {
      await _channel?.sink.close();
    } catch (_) {
      // Ignore close errors on already-closed sockets.
    }
    _channel = null;
  }

  /// Intentionally closes the connection and cancels all timers.
  Future<void> disconnect() async {
    _manualDisconnect = true;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _closeChannelOnly();
    _setLinkState(LinkState.disconnected);
  }

  /// Disposes the socket permanently.
  Future<void> dispose() async {
    _disposed = true;
    await disconnect();
  }
}

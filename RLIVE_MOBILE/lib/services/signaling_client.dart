import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Small typed-event wrapper around the RLIVE WebSocket signaling protocol.
///
/// Use a secure wss:// endpoint in production. The server URL must be supplied
/// by the app environment; never ship production credentials in this file.
class SignalingClient {
  SignalingClient(this.serverUri);

  final Uri serverUri;
  WebSocketChannel? _channel;
  final StreamController<Map<String, dynamic>> _events =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get events => _events.stream;
  bool get isConnected => _channel != null;

  Future<void> connect() async {
    if (_channel != null) return;
    final channel = WebSocketChannel.connect(serverUri);
    _channel = channel;
    channel.stream.listen(
      (dynamic raw) {
        try {
          final decoded = jsonDecode(raw as String);
          if (decoded is Map<String, dynamic>) _events.add(decoded);
        } catch (_) {
          _events.addError(const FormatException('Invalid signaling event'));
        }
      },
      onError: (Object error, StackTrace stack) {
        _events.addError(error, stack);
        _channel = null;
      },
      onDone: () {
        _channel = null;
      },
      cancelOnError: false,
    );
    await channel.ready;
  }

  void joinRandom() => _send({'type': 'join_random'});
  void sendPing() => _send({'type': 'ping'});
  void leaveQueue() => _send({'type': 'leave_queue'});
  void leaveCall() => _send({'type': 'leave_call'});

  void sendSignal({
    required String kind,
    required Map<String, dynamic> data,
  }) {
    if (!const {'offer', 'answer', 'ice'}.contains(kind)) {
      throw ArgumentError.value(kind, 'kind', 'Unsupported signal kind');
    }
    _send({
      'type': 'signal',
      'payload': {'kind': kind, 'data': data},
    });
  }

  void _send(Map<String, dynamic> message) {
    final channel = _channel;
    if (channel == null) {
      throw StateError('Signaling client is not connected');
    }
    channel.sink.add(jsonEncode(message));
  }

  Future<void> close() async {
    final channel = _channel;
    _channel = null;
    await channel?.sink.close();
  }

  Future<void> dispose() async {
    await close();
    await _events.close();
  }
}

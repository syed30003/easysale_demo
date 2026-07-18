import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/io.dart';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:web_socket_channel/status.dart' as ws_status;
// ...
enum WebSocketStatus {
  connecting,
  connected,
  disconnected,
  error,
}

class WebSocketService {
  IOWebSocketChannel? _channel;
  WebSocketStatus _status = WebSocketStatus.disconnected;
  Function(WebSocketStatus)? onStatusChange;
  Function(String)? onMessage;
  Function(Map<String, dynamic>)? onServerError; // New callback for success:false

  Timer? _reconnectTimer;
  final String baseUrl;
  final String token;
  bool _manualDisconnect = false;

  WebSocketService({
    required this.baseUrl,
    required this.token,
    this.onStatusChange,
    this.onMessage,
    this.onServerError,
  });

  WebSocketStatus get status => _status;

  void connect() {
    _updateStatus(WebSocketStatus.connecting);

    try {
      final uri = Uri.parse("$baseUrl?token=$token");
      _manualDisconnect = false;
      _channel = IOWebSocketChannel.connect(uri);

      _updateStatus(WebSocketStatus.connected);
      if (kDebugMode) {
        print("✅ Connected to WebSocket: $uri");
      }

      _channel!.stream.listen(
            (message) {
          if (kDebugMode) print("📩 Received: $message");
          _handleIncomingMessage(message);
        },
        onError: (error) {
          if (kDebugMode) print("❌ WebSocket error: $error");
          _updateStatus(WebSocketStatus.error);
          _scheduleReconnect();
        },
        onDone: () {
          if (kDebugMode) print("🔌 WebSocket connection closed");
          _updateStatus(WebSocketStatus.disconnected);
          if (!_manualDisconnect) _scheduleReconnect();
        },
      );
    } catch (e) {
      print("❌ Connection failed: $e");
      _updateStatus(WebSocketStatus.error);
      _scheduleReconnect();
    }
  }

  void _handleIncomingMessage(String message) {
    try {
      Map<String,dynamic> data = jsonDecode(message);
      // Trigger server error callback if success:false
      if (data['success'] == false) {
        onServerError?.call(data);
        disconnect(autoReconnect: false);
        return;
      }
        } catch (_) {
      // not JSON, ignore
    }

    // Normal message callback
    onMessage?.call(message);
  }

  void send(String data) {
    if (_status == WebSocketStatus.connected && _channel != null) {
      if (kDebugMode) print("📤 Sending: $data");
      _channel!.sink.add(data);
    } else {
      if (kDebugMode) print("⚠️ Cannot send message. Not connected.");
    }
  }

  void disconnect({bool autoReconnect = false}) {
    _manualDisconnect = !autoReconnect;
    _reconnectTimer?.cancel();
    _channel?.sink.close(ws_status.goingAway);
    _updateStatus(WebSocketStatus.disconnected);
    if (kDebugMode) {
      print("🔒 WebSocket disconnected (autoReconnect: $autoReconnect)");
    }
  }

  void _scheduleReconnect() {
    if (_manualDisconnect) return;
    _reconnectTimer?.cancel();
    if (kDebugMode) print("⏳ Reconnecting in 5 seconds...");
    _reconnectTimer = Timer(const Duration(seconds: 5), connect);
  }

  void _updateStatus(WebSocketStatus newStatus) {
    _status = newStatus;
    onStatusChange?.call(newStatus);
  }
}

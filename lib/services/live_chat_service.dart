import 'package:socket_io_client/socket_io_client.dart' as io;

import 'api_client.dart';

class LiveChatService {
  io.Socket? _socket;
  String? _token;
  bool get connected => _socket?.connected == true;

  void connect({
    required String token,
    required void Function(Map<String, dynamic>) onMessage,
    required void Function() onRequestChanged,
    required void Function() onReconnect,
  }) {
    if (_token == token && _socket != null) return;
    disconnect();
    _token = token;
    final socket = io.io(
      ApiClient.baseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableForceNew()
          .setAuth({'token': token})
          .build(),
    );
    _socket = socket;
    socket.on('message:new', (data) {
      if (data is Map) onMessage(Map<String, dynamic>.from(data));
    });
    socket.on('request:received', (_) => onRequestChanged());
    socket.on('request:accepted', (_) => onRequestChanged());
    socket.onConnect((_) => onReconnect());
    socket.connect();
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
    _token = null;
  }
}

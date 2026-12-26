import 'package:socket_io_client/socket_io_client.dart' as io;

import 'api_client.dart';

class LiveChatService {
  static const events = [
    'message:new',
    'request:received',
    'request:accepted',
    'request:withdrawn',
    'plan:rescheduled',
    'plan:cancelled',
  ];

  io.Socket? _socket;
  String? _token;
  bool get connected => _socket?.connected == true;

  void connect({
    required String token,
    required void Function(String event, Map<String, dynamic> data) onEvent,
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
    for (final event in events) {
      socket.on(event, (data) {
        if (data is Map) onEvent(event, Map<String, dynamic>.from(data));
      });
    }
    socket.onConnect((_) => onReconnect());
    socket.connect();
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
    _token = null;
  }
}

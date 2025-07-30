import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class SocketService {
  static final SocketService _instance = SocketService._internal();

  factory SocketService() => _instance;

  SocketService._internal();

  late IO.Socket socket;
  bool _initialized = false;
  Completer<void>? _completer;

  Future<void> init(String userId, String token) {
    if (_initialized) {
      return Future.value(); // Already initialized
    }

    if (_completer != null) {
      return _completer!.future; // already initializing, return the same future
    }

    _completer = Completer();

    socket = IO.io('http://192.168.1.211:3000', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': false,
      'extraHeaders': {'Authorization': 'Bearer $token'},
    });

    socket.onConnect((_) {
      print('Socket connected');
      socket.emit('register', userId);
      _initialized = true;
      _completer?.complete();
    });

    socket.onDisconnect((_) {
      print('Socket disconnected');
      _initialized = false; // Mark as disconnected if needed
    });

    socket.onError((err) {
      print('Socket error: $err');
      if (!(_completer?.isCompleted ?? true)) {
        _completer?.completeError(err);
      }
    });

    socket.connect();

    return _completer!.future;
  }

  IO.Socket getSocket() {
    if (!_initialized) {
      throw Exception(
        'Socket is not initialized. Call init() first and await it.',
      );
    }
    return socket;
  }
}
